/*
 * SPDX-License-Identifier: MIT
 *
 * libtulip-locfix.dylib — unblock locationd & restore Settings -> Privacy & Security -> Location Services
 * on ios-tulip (iOS 16.7.16).
 *
 * Roles (strictly gated by getprogname()):
 *   1. locationd:
 *        - Bypasses -[CLMescalSigner initInSilo:] FairPlay SAP deadlock (releases self, returns nil).
 *        - Guards broken directory symlinks in -[NSURL checkResourceIsReachableAndReturnError:].
 *        - Disables CLSilo shared cohorts if CLAutoCohortUtilities exists.
 *        - Seeds initial LocationServicesEnabledIn8.0 = true (when unset) & MobileGestalt CacheExtra.
 *   2. Preferences (Settings.app):
 *        - Overrides PSCapabilityManager "location-services" & "gps" -> YES.
 *        - Hooks PUIPrivacyController / PSUIPrivacyController so missing CommCenter subscription info
 *          does not set _cachedLocationServicesAvailableValue = NO and strip _locationSpecifier from
 *          Settings -> Privacy & Security.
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

#define MG_CACHE_PATH "/private/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist"
#define MG_KEY_LOCATION_SERVICES "0pY9r1XBV1duZ8HO3tBvFg"
#define MG_KEY_GPS               "ZiSlYxYSkyaYImU3lrSXWw"

#define LOCD_PREF_PATH "/private/var/mobile/Library/Preferences/com.apple.locationd.plist"
#define MOBILE_UID     501

#define NS_PLIST_BINARY_V1   200UL
#define NS_PLIST_MUTABLE_ALL 2UL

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

static id
nsstr(const char *s)
{
	Class cls = objc_getClass("NSString");
	if (cls == Nil || s == NULL) {
		return nil;
	}
	return ((id (*)(Class, SEL, const char *))objc_msgSend)(cls,
	    sel_registerName("stringWithUTF8String:"), s);
}

static id
nsbool_true(void)
{
	Class cls = objc_getClass("NSNumber");
	if (cls == Nil) {
		return nil;
	}
	return ((id (*)(Class, SEL, bool))objc_msgSend)(cls,
	    sel_registerName("numberWithBool:"), true);
}

/* ================================================================================================
 * ROLE A: Preferences (Settings.app) — restore Privacy & Security -> Location Services row
 * ================================================================================================ */

static volatile int g_pscap_done = 0;
static volatile int g_pui_hooked = 0;
static IMP g_orig_pui_specifiers = NULL;
static IMP g_orig_pui_update_vis = NULL;

static void
ms_hook(Class cls, SEL sel, IMP repl, IMP *orig_out)
{
	Method m = cls != Nil ? class_getInstanceMethod(cls, sel) : NULL;
	if (m == NULL) {
		return;
	}
	IMP old = method_getImplementation(m);
	if (!class_addMethod(cls, sel, repl, method_getTypeEncoding(m))) {
		old = method_setImplementation(class_getInstanceMethod(cls, sel), repl);
	}
	if (orig_out != NULL) {
		*orig_out = old;
	}
}

static id
hook_pui_cached_loc_avail(id self, SEL sel)
{
	(void)self;
	(void)sel;
	return nsbool_true();
}

static void
hook_pui_refresh_loc_avail(id self, SEL sel)
{
	(void)sel;
	SEL set_sel = sel_registerName("set_cachedLocationServicesAvailableValue:");
	if (((bool (*)(id, SEL, SEL))objc_msgSend)(self, sel_registerName("respondsToSelector:"), set_sel)) {
		((void (*)(id, SEL, id))objc_msgSend)(self, set_sel, nsbool_true());
	}
}

static id
get_location_specifier_ivar(id self)
{
	if (self == nil) {
		return nil;
	}
	Ivar iv = class_getInstanceVariable(object_getClass(self), "_locationSpecifier");
	if (iv == NULL) {
		return nil;
	}
	return object_getIvar(self, iv);
}

static id
hook_pui_specifiers(id self, SEL sel)
{
	id specs = ((id (*)(id, SEL))g_orig_pui_specifiers)(self, sel);
	id loc_spec = get_location_specifier_ivar(self);

	if (specs != nil && loc_spec != nil) {
		bool has = ((bool (*)(id, SEL, id))objc_msgSend)(specs,
		    sel_registerName("containsObject:"), loc_spec);
		if (!has && ((bool (*)(id, SEL, SEL))objc_msgSend)(specs,
		    sel_registerName("respondsToSelector:"), sel_registerName("insertObject:atIndex:"))) {
			unsigned long cnt = ((unsigned long (*)(id, SEL))objc_msgSend)(specs,
			    sel_registerName("count"));
			unsigned long idx = cnt >= 1 ? 1UL : 0UL;
			((void (*)(id, SEL, id, unsigned long))objc_msgSend)(specs,
			    sel_registerName("insertObject:atIndex:"), loc_spec, idx);
			locfix_say("tulip-locfix: reinserted LOCATION_SERVICES specifier into Privacy pane\n");
		}
	}
	return specs;
}

static void
hook_pui_update_vis(id self, SEL sel)
{
	SEL set_sel = sel_registerName("set_cachedLocationServicesAvailableValue:");
	if (((bool (*)(id, SEL, SEL))objc_msgSend)(self, sel_registerName("respondsToSelector:"), set_sel)) {
		((void (*)(id, SEL, id))objc_msgSend)(self, set_sel, nsbool_true());
	}
	if (g_orig_pui_update_vis != NULL) {
		((void (*)(id, SEL))g_orig_pui_update_vis)(self, sel);
	}
	id loc_spec = get_location_specifier_ivar(self);
	if (loc_spec != nil &&
	    ((bool (*)(id, SEL, SEL))objc_msgSend)(self, sel_registerName("respondsToSelector:"),
	    sel_registerName("containsSpecifier:")) &&
	    !((bool (*)(id, SEL, id))objc_msgSend)(self, sel_registerName("containsSpecifier:"), loc_spec) &&
	    ((bool (*)(id, SEL, SEL))objc_msgSend)(self, sel_registerName("respondsToSelector:"),
	    sel_registerName("insertSpecifier:atIndex:"))) {
		((void (*)(id, SEL, id, long))objc_msgSend)(self,
		    sel_registerName("insertSpecifier:atIndex:"), loc_spec, 1L);
	}
}

static void
try_hook_preferences_classes(void)
{
	if (!__atomic_load_n(&g_pscap_done, __ATOMIC_ACQUIRE)) {
		Class cap_cls = objc_getClass("PSCapabilityManager");
		if (cap_cls != Nil && __atomic_exchange_n(&g_pscap_done, 1, __ATOMIC_ACQ_REL) == 0) {
			id mgr = ((id (*)(Class, SEL))objc_msgSend)(cap_cls, sel_registerName("sharedManager"));
			id yes = nsbool_true();
			SEL ov_sel = sel_registerName("setOverrideValue:forKey:");
			if (mgr != nil && yes != nil &&
			    ((bool (*)(id, SEL, SEL))objc_msgSend)(mgr, sel_registerName("respondsToSelector:"), ov_sel)) {
				((void (*)(id, SEL, id, id))objc_msgSend)(mgr, ov_sel, yes, nsstr("location-services"));
				((void (*)(id, SEL, id, id))objc_msgSend)(mgr, ov_sel, yes, nsstr("gps"));
				locfix_say("tulip-locfix: Preferences PSCapabilityManager overrides set (location-services, gps)\n");
			}
		}
	}

	if (!__atomic_load_n(&g_pui_hooked, __ATOMIC_ACQUIRE)) {
		static const char *const names[] = {
			"PUIPrivacyController",
			"PSUIPrivacyController",
			"PrivacyController",
		};
		for (unsigned i = 0; i < sizeof(names) / sizeof(names[0]); i++) {
			Class cls = objc_getClass(names[i]);
			if (cls != Nil && __atomic_exchange_n(&g_pui_hooked, 1, __ATOMIC_ACQ_REL) == 0) {
				IMP dummy = NULL;
				ms_hook(cls, sel_registerName("_cachedLocationServicesAvailableValue"),
				    (IMP)hook_pui_cached_loc_avail, &dummy);
				ms_hook(cls, sel_registerName("refreshLocationServicesAvailable"),
				    (IMP)hook_pui_refresh_loc_avail, &dummy);
				ms_hook(cls, sel_registerName("specifiers"),
				    (IMP)hook_pui_specifiers, &g_orig_pui_specifiers);
				ms_hook(cls, sel_registerName("updateLocationServicesVisibility"),
				    (IMP)hook_pui_update_vis, &g_orig_pui_update_vis);
				locfix_say("tulip-locfix: hooked %s for Location Services row visibility\n", names[i]);
				break;
			}
		}
	}
}

static void
on_prefs_image_added(const struct mach_header *mh, intptr_t slide)
{
	(void)mh;
	(void)slide;
	if (!__atomic_load_n(&g_pscap_done, __ATOMIC_RELAXED) ||
	    !__atomic_load_n(&g_pui_hooked, __ATOMIC_RELAXED)) {
		try_hook_preferences_classes();
	}
}

/* ================================================================================================
 * ROLE B: locationd — Mescal bypass, bundle symlink guard & initial switch seeding
 * ================================================================================================ */

static id
load_mutable_plist_dict(const char *path, struct stat *st_out)
{
	struct stat st;
	Class data_cls = objc_getClass("NSData");
	Class ser_cls = objc_getClass("NSPropertyListSerialization");
	Class dict_cls = objc_getClass("NSDictionary");
	id path_str, data, plist;
	unsigned long fmt = 0;
	id err = nil;

	if (data_cls == Nil || ser_cls == Nil || dict_cls == Nil) {
		return nil;
	}
	if (stat(path, &st) != 0 || st.st_size <= 0 || st.st_size > (8 * 1024 * 1024)) {
		return nil;
	}
	if (st_out != NULL) {
		*st_out = st;
	}
	path_str = nsstr(path);
	if (path_str == nil) {
		return nil;
	}
	data = ((id (*)(Class, SEL, id))objc_msgSend)(data_cls,
	    sel_registerName("dataWithContentsOfFile:"), path_str);
	if (data == nil) {
		return nil;
	}
	plist = ((id (*)(Class, SEL, id, unsigned long, unsigned long *, id *))objc_msgSend)(ser_cls,
	    sel_registerName("propertyListWithData:options:format:error:"),
	    data, NS_PLIST_MUTABLE_ALL, &fmt, &err);
	if (plist == nil) {
		return nil;
	}
	if (!((bool (*)(id, SEL, Class))objc_msgSend)(plist,
	    sel_registerName("isKindOfClass:"), dict_cls)) {
		return nil;
	}
	return plist;
}

static bool
save_binary_plist_atomic(const char *path, id plist, uid_t uid, gid_t gid, mode_t mode)
{
	char tmp[512];
	Class ser_cls = objc_getClass("NSPropertyListSerialization");
	id err = nil, out_data;
	const void *bytes;
	unsigned long len;
	int fd;
	ssize_t wr;

	if (ser_cls == Nil || plist == nil) {
		return false;
	}
	out_data = ((id (*)(Class, SEL, id, unsigned long, unsigned long, id *))objc_msgSend)(ser_cls,
	    sel_registerName("dataWithPropertyList:format:options:error:"),
	    plist, NS_PLIST_BINARY_V1, 0UL, &err);
	if (out_data == nil) {
		return false;
	}
	bytes = ((const void *(*)(id, SEL))objc_msgSend)(out_data, sel_registerName("bytes"));
	len = ((unsigned long (*)(id, SEL))objc_msgSend)(out_data, sel_registerName("length"));
	if (bytes == NULL || len == 0) {
		return false;
	}
	snprintf(tmp, sizeof(tmp), "%s.locfix", path);
	fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC, mode);
	if (fd < 0) {
		return false;
	}
	wr = write(fd, bytes, (size_t)len);
	(void)fsync(fd);
	close(fd);
	if (wr != (ssize_t)len) {
		unlink(tmp);
		return false;
	}
	(void)chown(tmp, uid, gid);
	(void)chmod(tmp, mode);
	if (rename(tmp, path) != 0) {
		unlink(tmp);
		return false;
	}
	return true;
}

static id
dict_get(id dict, const char *key)
{
	id k = nsstr(key);
	if (dict == nil || k == nil) {
		return nil;
	}
	return ((id (*)(id, SEL, id))objc_msgSend)(dict, sel_registerName("objectForKey:"), k);
}

static void
dict_set(id dict, const char *key, id val)
{
	id k = nsstr(key);
	if (dict == nil || k == nil || val == nil) {
		return;
	}
	((void (*)(id, SEL, id, id))objc_msgSend)(dict, sel_registerName("setObject:forKey:"), val, k);
}

static bool
obj_is_true(id obj)
{
	if (obj == nil) {
		return false;
	}
	if (!((bool (*)(id, SEL, SEL))objc_msgSend)(obj,
	    sel_registerName("respondsToSelector:"), sel_registerName("boolValue"))) {
		return false;
	}
	return ((bool (*)(id, SEL))objc_msgSend)(obj, sel_registerName("boolValue"));
}

static void
ensure_mg_location_capabilities(void)
{
	Class pool_cls = objc_getClass("NSAutoreleasePool");
	Class mdict_cls = objc_getClass("NSMutableDictionary");
	Class dict_cls = objc_getClass("NSDictionary");
	id pool = pool_cls != Nil ? ((id (*)(Class, SEL))objc_msgSend)(pool_cls, sel_registerName("new")) : nil;
	struct stat st;
	id cache = load_mutable_plist_dict(MG_CACHE_PATH, &st);
	id extra, yes = nsbool_true();
	bool changed = false;

	if (cache != nil && yes != nil && mdict_cls != Nil && dict_get(cache, "CacheData") != nil) {
		extra = dict_get(cache, "CacheExtra");
		if (extra == nil || !((bool (*)(id, SEL, Class))objc_msgSend)(extra,
		    sel_registerName("isKindOfClass:"), dict_cls)) {
			extra = ((id (*)(Class, SEL))objc_msgSend)(mdict_cls, sel_registerName("dictionary"));
			dict_set(cache, "CacheExtra", extra);
		}
		if (extra != nil) {
			if (!obj_is_true(dict_get(extra, MG_KEY_LOCATION_SERVICES))) {
				dict_set(extra, MG_KEY_LOCATION_SERVICES, yes);
				changed = true;
			}
			if (!obj_is_true(dict_get(extra, MG_KEY_GPS))) {
				dict_set(extra, MG_KEY_GPS, yes);
				changed = true;
			}
		}
		if (changed) {
			bool ok = save_binary_plist_atomic(MG_CACHE_PATH, cache,
			    st.st_uid, st.st_gid, st.st_mode & 07777);
			locfix_say("tulip-locfix: enabled location-services & gps in MobileGestalt CacheExtra (%s)\n",
			    ok ? "ok" : "write failed");
		}
	}
	if (pool != nil) {
		((void (*)(id, SEL))objc_msgSend)(pool, sel_registerName("drain"));
	}
}

static void
ensure_dir(const char *path, uid_t uid, gid_t gid, mode_t mode)
{
	struct stat st;
	if (stat(path, &st) != 0) {
		if (mkdir(path, mode) == 0) {
			(void)chown(path, uid, gid);
			(void)chmod(path, mode);
		}
	}
}

static void
ensure_location_switch_default(void)
{
	Class pool_cls = objc_getClass("NSAutoreleasePool");
	Class mdict_cls = objc_getClass("NSMutableDictionary");
	id pool = pool_cls != Nil ? ((id (*)(Class, SEL))objc_msgSend)(pool_cls, sel_registerName("new")) : nil;
	struct stat st;
	id dict, yes = nsbool_true();

	ensure_dir("/private/var/root/Library", 0, 0, 0755);
	ensure_dir("/private/var/root/Library/Caches", 0, 0, 0755);
	ensure_dir("/private/var/root/Library/Caches/locationd", 0, 0, 0755);
	ensure_dir("/private/var/db/locationd", 0, 0, 0755);
	ensure_dir("/private/var/mobile/Library/locationd", MOBILE_UID, MOBILE_UID, 0755);

	if (mdict_cls != Nil && yes != nil) {
		dict = load_mutable_plist_dict(LOCD_PREF_PATH, &st);
		if (dict == nil) {
			dict = ((id (*)(Class, SEL))objc_msgSend)(mdict_cls, sel_registerName("dictionary"));
		}
		if (dict != nil && dict_get(dict, "LocationServicesEnabledIn8.0") == nil) {
			dict_set(dict, "LocationServicesEnabledIn7.0", yes);
			dict_set(dict, "LocationServicesEnabledIn8.0", yes);
			if (save_binary_plist_atomic(LOCD_PREF_PATH, dict, MOBILE_UID, MOBILE_UID, 0600)) {
				locfix_say("tulip-locfix: seeded initial LocationServicesEnabledIn8.0 = true\n");
			}
		}
	}
	if (pool != nil) {
		((void (*)(id, SEL))objc_msgSend)(pool, sel_registerName("drain"));
	}
}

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
on_locd_image_added(const struct mach_header *mh, intptr_t slide)
{
	(void)mh;
	(void)slide;
	if (!__atomic_load_n(&g_mescal_hooked, __ATOMIC_RELAXED)) {
		(void)try_hook_mescal_signer();
	}
}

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
		id domain = nsstr("NSCocoaErrorDomain");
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

	if (prog == NULL) {
		return;
	}
	if (strcmp(prog, "Preferences") == 0) {
		g_console = open("/dev/console", O_WRONLY | O_NOCTTY | O_CLOEXEC);
		_dyld_register_func_for_add_image(on_prefs_image_added);
		try_hook_preferences_classes();
		return;
	}
	if (strcmp(prog, "locationd") != 0) {
		return;
	}
	g_console = open("/dev/console", O_WRONLY | O_NOCTTY | O_CLOEXEC);
	ensure_mg_location_capabilities();
	ensure_location_switch_default();
	separate_silos();
	guard_bundle_paths();
	if (!try_hook_mescal_signer()) {
		_dyld_register_func_for_add_image(on_locd_image_added);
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
