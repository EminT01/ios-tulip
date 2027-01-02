#import <Foundation/Foundation.h>
#include <arpa/inet.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <ifaddrs.h>
#include <pthread.h>
#include <string.h>
#include <sys/sysctl.h>
#include <unistd.h>
typedef CFTypeRef (*sc_cre_t)(CFAllocatorRef, CFStringRef, void *, void *);
typedef Boolean (*sc_set_t)(CFTypeRef, CFStringRef, CFPropertyListRef);
typedef Boolean (*sc_rem_t)(CFTypeRef, CFStringRef);
extern void locfix_say(const char *fmt, ...);
#define csc_log(m) locfix_say("%s",(m))
static int wifi_has_ip(void) {
  struct ifaddrs *ia = NULL, *p;
  if (getifaddrs(&ia) != 0) return 0;
  int ok = 0;
  for (p = ia; p; p = p->ifa_next) {
    if (!p->ifa_name || strcmp(p->ifa_name, "en0") != 0) continue;
    if (!p->ifa_addr || p->ifa_addr->sa_family != AF_INET) continue;
    uint32_t a = ntohl(((struct sockaddr_in *)p->ifa_addr)->sin_addr.s_addr);
    if (a && (a >> 16) != 0xa9fe) { ok = 1; break; }
  }
  freeifaddrs(ia); return ok;
}
static NSString *kv(NSString *s, NSString *k) {
  NSRange r = [s rangeOfString:k]; if (r.location == NSNotFound) return nil;
  NSString *t = [s substringFromIndex:NSMaxRange(r)];
  NSRange sp = [t rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@" |"]];
  return sp.location == NSNotFound ? t : [t substringToIndex:sp.location];
}
static void *csc_thr(void *u) { (void)u;
  locfix_say("TULIP CELL_SC: t1\n");
  void *h = dlopen("/System/Library/Frameworks/SystemConfiguration.framework/SystemConfiguration", RTLD_LAZY);
  if (!h) { csc_log("TULIP CELL_SC: dlopen fail\n"); return NULL; }
  locfix_say("TULIP CELL_SC: t2\n");
  sc_cre_t cre = dlsym(h, "SCDynamicStoreCreate");
  sc_set_t setv = dlsym(h, "SCDynamicStoreSetValue");
  sc_rem_t remv = dlsym(h, "SCDynamicStoreRemoveValue");
  CFTypeRef st = (cre && setv && remv) ? cre(NULL, CFSTR("tulip-cell-sc"), NULL, NULL) : NULL;
  if (!st) { csc_log("TULIP CELL_SC: store fail\n"); return NULL; }
  locfix_say("TULIP CELL_SC: t3\n");
  NSString *last = nil; int act = 0;
  int t4=0; for (;;) { @autoreleasepool {
    if (!t4) { t4=1; locfix_say("TULIP CELL_SC: t4\n"); }
    static char b[8192]; size_t sz = sizeof(b)-1; errno = 0;
    int rc = sysctlbyname("kern.tulip.cellular_state", b, &sz, NULL, 0), er = errno;
    int ok = (rc == 0); if (ok) b[sz<sizeof(b)?sz:sizeof(b)-1]=0;
    static int le=0; if (!ok && !le) { le=1; locfix_say("TULIP CELL_SC: sysctl rc=%d err=%d sz=%zu\n", rc, er, sz); }
    NSString *s = ok ? [NSString stringWithUTF8String:b] : @"";
    int wf = wifi_has_ip(), d1 = [s containsString:@"data=1"] && !wf;
    static int lp = -1;
    int st_k = ok*4 + wf*2 + d1;
    if (st_k != lp) { lp = st_k; locfix_say("TULIP CELL_SC: st ok=%d w=%d d1=%d len=%zu\n", ok, wf, d1, sz); }
    NSString *ip = d1 ? kv(s, @"ip=") : nil, *gw = d1 ? kv(s, @"gw=") : nil;
    NSString *mk = d1 ? kv(s, @"mask=") : nil;
    NSMutableArray *dns = [NSMutableArray array];
    NSRange dr = [s rangeOfString:@"dns="];
    if (d1 && dr.location != NSNotFound) {
      NSString *t = [s substringFromIndex:NSMaxRange(dr)];
      for (NSString *tok in [t componentsSeparatedByString:@" "]) {
        if ([tok rangeOfString:@"="].location != NSNotFound || [tok isEqualToString:@"|"]) break;
        if (tok.length > 6) [dns addObject:tok];
      }
    }
    if (ip.length && gw.length && mk.length) {
      NSString *sig = [NSString stringWithFormat:@"%@/%@/%@/%@", ip, gw, mk, [dns componentsJoinedByString:@","]];
      if (!act || ![last isEqualToString:sig]) {
        NSDictionary *v4 = @{@"Addresses":@[ip],@"SubnetMasks":@[mk],@"Router":gw,@"InterfaceName":@"en1"};
        NSDictionary *gv = @{@"PrimaryInterface":@"en1",@"PrimaryService":@"tulip-4g",@"Router":gw};
        Boolean r1 = setv(st, CFSTR("State:/Network/Service/tulip-4g/IPv4"), (__bridge CFDictionaryRef)v4);
        Boolean r2 = setv(st, CFSTR("State:/Network/Global/IPv4"), (__bridge CFDictionaryRef)gv);
        Boolean r3 = 1;
        if (dns.count) {
          NSDictionary *dd = @{@"ServerAddresses":dns};
          r3 = setv(st, CFSTR("State:/Network/Service/tulip-4g/DNS"), (__bridge CFDictionaryRef)dd);
          (void)setv(st, CFSTR("State:/Network/Global/DNS"), (__bridge CFDictionaryRef)dd);
        }
        last = sig; act = 1;
        csc_log(r1 && r2 && r3 ? "TULIP CELL_SC: set OK\n" : "TULIP CELL_SC: set ERR\n");
      }
    } else if (act) {
      remv(st, CFSTR("State:/Network/Service/tulip-4g/IPv4"));
      remv(st, CFSTR("State:/Network/Service/tulip-4g/DNS"));
      act = 0; last = nil; csc_log("TULIP CELL_SC: cleared\n");
    }
    sleep(3);
  } }
}
__attribute__((constructor)) static void csc_init(void) {
  const char *p = getprogname(); if (!p || strcmp(p, "locationd") != 0) return;
  locfix_say("TULIP CELL_SC: init\n");
  pthread_t t; pthread_attr_t a; pthread_attr_init(&a);
  pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED);
  pthread_create(&t, &a, csc_thr, NULL); pthread_attr_destroy(&a);
}
