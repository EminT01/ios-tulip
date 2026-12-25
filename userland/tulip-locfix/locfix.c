/*
 * SPDX-License-Identifier: MIT
 *
 * libtulip-locfix.dylib — unblock locationd & Settings -> Privacy & Security on ios-tulip (iOS 16.7.16).
 *
 * Adapted from frxncyyy/ios-denniz (locfix2, MIT) and melvincarroz/ios-hyper
 * (components/location/inject_locationd.c, MIT).
 *
 * Root cause on non-FairPlay XNU ports:
 *   1. locationd creates a CLMescalSigner on one of its dispatch silos and calls
 *      -[CLMescalSigner initInSilo:], which performs a synchronous FairPlay SAP MIG request
 *      to fairplayd.H2. Without FairPlayIOKit, fairplayd exits immediately and never replies,
 *      deadlocking the silo, locationd's main queue, Settings -> Privacy & Security, and any
 *      app waiting synchronously on CoreLocation authorization at launch.
 *      Apple's own failure branch in -[CLMescalSigner initInSilo:] simply releases `self`
 *      and returns `nil`, continuing without Mescal signing. Replacing `initInSilo:` with
 *      that exact failure return avoids the deadlock cleanly.
 *   2. Guard -[NSURL checkResourceIsReachableAndReturnError:] for directory file URLs whose
 *      symlink target does not exist on the unpacked HFS+ rootfs (prevents strlen(NULL) SIGSEGV
 *      during LocationBundles client registration).
 *   3. Disable CLSilo shared cohort queues when CLAutoCohortUtilities is present.
 *
 * Standby-friendly by design: spawns zero background polling threads by default so screen-off
 * idle current (~82 mA on tulip) is completely unaffected. Pass `lv_locfix_watch=1` in boot-args
 * to enable an optional 30 s diagnostic spin watchdog.
 */

#include <errno.h>
#include <fcntl.h>
#include <mach-o/dyld.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/sysctl.h>
#include <unistd.h>

#ifndef nil
#define nil ((id)0)
#endif
#ifndef Nil
#define Nil ((Class)0)
#endif

#define INIT_IN_SILO_TYPES "@24@0:8@16"
#define REACHABLE_TYPES    "B24@0:8^@16"
#define NO_SUCH_FILE       260

static int g_console = -1;
static IMP g_orig_init_in_silo = NULL;
static IMP g_orig_reachable = NULL;
static volatile int g_mescal_hooked = 0;

static void
locfix_say(const char *fmt, ...)
{
	char line[320];
	va_list ap;
	int n, fd;

	va_start(ap, fmt);
	n = vsnprintf(line, sizeof(line), fmt, ap);
	va_end(ap);
	if (n <= 0) {
		return;
	}
	if ((size_t)n >= sizeof(line)) {
		n = (int)sizeof(line) - 1;
	}
	if (g_console >= 0) {
		(void)write(g_console, line, (size_t)n);
		return;
	}
	fd = open("/dev/console", O_WRONLY | O_NOCTTY);
	if (fd >= 0) {
		(void)write(fd, line, (size_t)n);
		close(fd);
	}
}

/* ---- 1. CLMescalSigner -[CLMescalSigner initInSilo:] -> release self & return nil ---- */

static id
hook_init_in_silo(id self, SEL sel, id silo)
{
	static int told = 0;
	(void)sel;
	(void)silo;
	if (!__atomic_exchange_n(&told, 1, __ATOMIC_RELAXED)) {
		locfix_say("tulip-locfix: CLMescalSigner initInSilo: bypassed (orig %p), locationd unlocked\n",
		    (void *)g_orig_init_in_silo);
	}
	((void (*)(id, SEL))objc_msgSend)(self, sel_registerName("release"));
	return nil;
}

static bool
try_hook_mescal_signer(void)
{
	if (__atomic_load_n(&g_mescal_hooked, __ATOMIC_ACQUIRE)) {
		return true;
	}
	Class signer = objc_getClass("CLMescalSigner");
	if (signer == Nil) {
		return false;
	}
	Method m = class_getInstanceMethod(signer, sel_registerName("initInSilo:"));
	if (m == NULL) {
		locfix_say("tulip-locfix: CLMescalSigner found without initInSilo:\n");
		__atomic_store_n(&g_mescal_hooked, 1, __ATOMIC_RELEASE);
		return true;
	}
	const char *types = method_getTypeEncoding(m);
	if (types == NULL || strcmp(types, INIT_IN_SILO_TYPES) != 0) {
		locfix_say("tulip-locfix: unexpected initInSilo: encoding '%s', skipping\n",
		    types ? types : "(null)");
		__atomic_store_n(&g_mescal_hooked, 1, __ATOMIC_RELEASE);
		return true;
	}
	if (!__atomic_exchange_n(&g_mescal_hooked, 1, __ATOMIC_ACQ_REL)) {
		g_orig_init_in_silo = method_getImplementation(m);
		method_setImplementation(m, (IMP)hook_init_in_silo);
		locfix_say("tulip-locfix: hooked -[CLMescalSigner initInSilo:]\n");
	}
	return true;
}

static void
on_image_added(const struct mach_header *mh, intptr_t slide)
{
	(void)mh;
	(void)slide;
	if (!__atomic_load_n(&g_mescal_hooked, __ATOMIC_RELAXED)) {
		(void)try_hook_mescal_signer();
	}
}

/* ---- 2. Guard broken directory symlinks in LocationBundles ---- */

static bool
url_bool(id url, const char *sel_name)
{
	return ((bool (*)(id, SEL))objc_msgSend)(url, sel_registerName(sel_name));
}

static bool
hook_reachable(id self, SEL sel, id *error)
{
	static int told = 0;
	bool yes = ((bool (*)(id, SEL, id *))g_orig_reachable)(self, sel, error);
	const char *path;
	struct stat st;

	if (!yes || !url_bool(self, "isFileURL") || !url_bool(self, "hasDirectoryPath")) {
		return yes;
	}
	path = ((const char *(*)(id, SEL))objc_msgSend)(self, sel_registerName("fileSystemRepresentation"));
	if (path == NULL) {
		return yes;
	}
	if (stat(path, &st) == 0 && S_ISDIR(st.st_mode)) {
		return yes;
	}
	if (__atomic_fetch_add(&told, 1, __ATOMIC_RELAXED) < 8) {
		locfix_say("tulip-locfix: broken bundle directory URL hidden: %.160s\n", path);
	}
	if (error != NULL) {
		Class err_cls = objc_getClass("NSError");
		Class str_cls = objc_getClass("NSString");
		id domain = str_cls == Nil ? nil :
		    ((id (*)(Class, SEL, const char *))objc_msgSend)(str_cls,
		    sel_registerName("stringWithUTF8String:"), "NSCocoaErrorDomain");
		*error = (err_cls == Nil || domain == nil) ? nil :
		    ((id (*)(Class, SEL, id, long, id))objc_msgSend)(err_cls,
		    sel_registerName("errorWithDomain:code:userInfo:"), domain, (long)NO_SUCH_FILE, nil);
	}
	return false;
}

static void
guard_bundle_paths(void)
{
	Class url = objc_getClass("NSURL");
	Method m = url != Nil ? class_getInstanceMethod(url,
	    sel_registerName("checkResourceIsReachableAndReturnError:")) : NULL;
	const char *types = m != NULL ? method_getTypeEncoding(m) : NULL;

	if (types == NULL || strcmp(types, REACHABLE_TYPES) != 0) {
		return;
	}
	g_orig_reachable = method_getImplementation(m);
	method_setImplementation(m, (IMP)hook_reachable);
}

/* ---- 3. Separate CLSilo cohorts when CLAutoCohortUtilities exists ---- */

static id
hook_no_cohorts(Class self, SEL sel)
{
	(void)self;
	(void)sel;
	return nil;
}

static bool
hook_no_auto_cohorts(Class self, SEL sel)
{
	(void)self;
	(void)sel;
	return false;
}

static void
separate_silos(void)
{
	Class silo = objc_getClass("CLSilo");
	Class auto_cls = objc_getClass("CLAutoCohortUtilities");
	if (silo == Nil || auto_cls == Nil) {
		return;
	}
	Method cfg = class_getClassMethod(silo, sel_registerName("globalConfiguration"));
	Method aut = class_getClassMethod(auto_cls, sel_registerName("autoCohortingEnabled"));
	if (cfg == NULL || aut == NULL) {
		return;
	}
	const char *t1 = method_getTypeEncoding(cfg);
	const char *t2 = method_getTypeEncoding(aut);
	if (t1 == NULL || t2 == NULL || strcmp(t1, "@16@0:8") != 0 || strcmp(t2, "B16@0:8") != 0) {
		return;
	}
	method_setImplementation(aut, (IMP)hook_no_auto_cohorts);
	method_setImplementation(cfg, (IMP)hook_no_cohorts);
	locfix_say("tulip-locfix: disabled CLSilo shared cohorts\n");
}

/* ---- 4. Optional CPU spin guard (off by default; enable via lv_locfix_watch=1) ---- */

static void *
spin_watch_thread(void *unused)
{
	struct rusage ru;
	uint64_t last_ms = 0, now_ms, delta;
	int spins = 0;

	(void)unused;
	pthread_setname_np("tulip.locwatch");
	if (getrusage(RUSAGE_SELF, &ru) == 0) {
		last_ms = (uint64_t)(ru.ru_utime.tv_sec + ru.ru_stime.tv_sec) * 1000ULL +
		    (uint64_t)(ru.ru_utime.tv_usec + ru.ru_stime.tv_usec) / 1000ULL;
	}
	for (;;) {
		sleep(30);
		if (getrusage(RUSAGE_SELF, &ru) != 0) {
			continue;
		}
		now_ms = (uint64_t)(ru.ru_utime.tv_sec + ru.ru_stime.tv_sec) * 1000ULL +
		    (uint64_t)(ru.ru_utime.tv_usec + ru.ru_stime.tv_usec) / 1000ULL;
		delta = now_ms >= last_ms ? now_ms - last_ms : 0;
		last_ms = now_ms;
		if (delta >= 20000ULL) {
			spins++;
			locfix_say("tulip-locfix: locationd CPU spin (%llu ms / 30 s, #%d)\n",
			    (unsigned long long)delta, spins);
			if (spins >= 2) {
				locfix_say("tulip-locfix: terminating spinning locationd for clean respawn\n");
				_exit(0);
			}
		} else {
			spins = 0;
		}
	}
	return NULL;
}

__attribute__((constructor))
static void
tulip_locfix_init(void)
{
	const char *prog = getprogname();
	char args[1024] = "";
	size_t asz = sizeof(args) - 1;

	if (prog == NULL || strcmp(prog, "locationd") != 0) {
		return;
	}
	g_console = open("/dev/console", O_WRONLY | O_NOCTTY | O_CLOEXEC);
	separate_silos();
	guard_bundle_paths();
	if (!try_hook_mescal_signer()) {
		_dyld_register_func_for_add_image(on_image_added);
	}
	if (sysctlbyname("kern.bootargs", args, &asz, NULL, 0) == 0 &&
	    strstr(args, "lv_locfix_watch=1") != NULL) {
		pthread_t th;
		pthread_attr_t attr;
		pthread_attr_init(&attr);
		pthread_attr_setdetachstate(&attr, PTHREAD_CREATE_DETACHED);
		(void)pthread_create(&th, &attr, spin_watch_thread, NULL);
		pthread_attr_destroy(&attr);
	}
}
