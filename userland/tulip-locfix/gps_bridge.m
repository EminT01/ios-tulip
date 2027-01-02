#import <Foundation/Foundation.h>
#import <CoreLocation/CoreLocation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <dlfcn.h>
#include <pthread.h>
#include <stdio.h>
#include <string.h>
#include <sys/sysctl.h>
#include <time.h>
#include <unistd.h>
#include <fcntl.h>
static void tl_log(const char *f, ...) {
 char b[192]; va_list a; va_start(a, f); int n = vsnprintf(b, sizeof(b), f, a); va_end(a);
 int fd = open("/dev/console", O_WRONLY|O_NOCTTY|O_NONBLOCK);
 if (fd >= 0 && n > 0) { write(fd, b, n < 192 ? n : 191); close(fd); }
}

@interface CLSimulationManager : NSObject
- (void)clearSimulatedLocations;
- (void)appendSimulatedLocation:(CLLocation *)location;
- (void)startLocationSimulation;
- (void)stopLocationSimulation;
- (void)flush;
@property (assign, nonatomic) uint8_t locationDeliveryBehavior;
@property (assign, nonatomic) uint8_t locationRepeatBehavior;
@end

@interface TLWlocDel : NSObject <NSURLSessionDelegate>
@end
@implementation TLWlocDel
- (void)URLSession:(NSURLSession *)s didReceiveChallenge:(NSURLAuthenticationChallenge *)c
 completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *))h {
    if ([c.protectionSpace.host isEqualToString:@"gs-loc.apple.com"] && c.protectionSpace.serverTrust)
        h(NSURLSessionAuthChallengeUseCredential, [NSURLCredential credentialForTrust:c.protectionSpace.serverTrust]);
    else h(NSURLSessionAuthChallengePerformDefaultHandling, nil);
}
@end

static int tl_norm_mac(const char *s, char *o, size_t n) {
    unsigned a,b,c,d,e,f;
    if (!s || sscanf(s, "%x:%x:%x:%x:%x:%x", &a,&b,&c,&d,&e,&f) != 6) return 0;
    snprintf(o, n, "%02x:%02x:%02x:%02x:%02x:%02x", a&255,b&255,c&255,d&255,e&255,f&255);
    return 1;
}
static int tl_pb_var(const uint8_t *p, size_t len, size_t *off, uint64_t *v) {
    uint64_t r = 0; int sh = 0;
    while (*off < len && sh < 64) {
        uint8_t b = p[(*off)++]; r |= (uint64_t)(b & 0x7f) << sh;
        if (!(b & 0x80)) { *v = r; return 1; }
        sh += 7;
    }
    return 0;
}
static void tl_pb_skip(const uint8_t *p, size_t len, size_t *off, int wt) {
    uint64_t v = 0;
    if (wt == 0) tl_pb_var(p, len, off, &v);
    else if (wt == 1) *off = (*off + 8 <= len) ? *off + 8 : len;
    else if (wt == 2) { if (tl_pb_var(p, len, off, &v) && v <= len - *off) *off += (size_t)v; else *off = len; }
    else if (wt == 5) *off = (*off + 4 <= len) ? *off + 4 : len;
    else *off = len;
}


typedef struct { CFTypeRef (*gp)(void *, CFStringRef); NSMutableArray *arr; CFRunLoopRef rl; int done; } TLScanCtx;
static void tl_scan_cb(void *d, CFArrayRef res, int err, void *c) {
    (void)d; (void)err; TLScanCtx *x = (TLScanCtx *)c;
    if (res && x && x->gp) {
        CFIndex n = CFArrayGetCount(res);
        for (CFIndex i = 0; i < n && x->arr.count < 12; i++) {
            CFTypeRef bs = x->gp((void *)CFArrayGetValueAtIndex(res, i), CFSTR("BSSID")); char mac[24];
            if (bs && CFGetTypeID(bs) == CFStringGetTypeID() &&
                tl_norm_mac([(__bridge NSString *)bs UTF8String], mac, sizeof(mac))) {
                NSString *ns = [NSString stringWithUTF8String:mac];
                if (![x->arr containsObject:ns]) [x->arr addObject:ns];
            }
        }
    }
    if (x) { x->done = 1; CFRunLoopStop(x->rl); }
}

static NSArray<NSString *> *tl_get_bssids(int do_scan) {
    NSMutableArray<NSString *> *arr = [NSMutableArray array];
    void *mw = dlopen("/System/Library/PrivateFrameworks/MobileWiFi.framework/MobileWiFi", RTLD_LAZY);
    if (mw) {
        void *(*mc)(CFAllocatorRef, int) = dlsym(mw, "WiFiManagerClientCreate");
        CFArrayRef (*cd)(void *) = dlsym(mw, "WiFiManagerClientCopyDevices");
        void *(*cn)(void *) = dlsym(mw, "WiFiDeviceClientCopyCurrentNetwork");
        CFTypeRef (*gp)(void *, CFStringRef) = dlsym(mw, "WiFiNetworkGetProperty");
        if (mc && cd && cn && gp) {
            void *m = mc(kCFAllocatorDefault, 0);
            if (m) {
                CFArrayRef ds = cd(m);
                if (ds && CFArrayGetCount(ds) > 0) {
                    void *net = cn((void *)CFArrayGetValueAtIndex(ds, 0));
                    if (net) {
                        CFTypeRef bs = gp(net, CFSTR("BSSID")); char mac[24];
                        if (bs && CFGetTypeID(bs) == CFStringGetTypeID() &&
                            tl_norm_mac([(__bridge NSString *)bs UTF8String], mac, sizeof(mac)))
                            [arr addObject:[NSString stringWithUTF8String:mac]];
                        CFRelease(net);
                    }
                }
                if (do_scan && ds && CFArrayGetCount(ds) > 0) {
                    int (*sa)(void *, CFDictionaryRef, void *, void *) = dlsym(mw, "WiFiDeviceClientScanAsync");
                    void (*sch)(void *, CFRunLoopRef, CFStringRef) = dlsym(mw, "WiFiManagerClientScheduleWithRunLoop");
                    void (*uns)(void *, CFRunLoopRef, CFStringRef) = dlsym(mw, "WiFiManagerClientUnscheduleFromRunLoop");
                    if (sa && sch && uns) {
                        TLScanCtx ctx = { gp, arr, CFRunLoopGetCurrent(), 0 };
                        sch(m, ctx.rl, kCFRunLoopDefaultMode);
                        if (sa((void *)CFArrayGetValueAtIndex(ds, 0), (__bridge CFDictionaryRef)@{}, (void *)tl_scan_cb, &ctx) == 0)
                            CFRunLoopRunInMode(kCFRunLoopDefaultMode, 4.0, false);
                        uns(m, ctx.rl, kCFRunLoopDefaultMode);
                    }
                }
                if (ds) CFRelease(ds);
                CFRelease(m);
            }
        }
    }
    @try {
        dlopen("/System/Library/PrivateFrameworks/CoreWiFi.framework/CoreWiFi", RTLD_LAZY);
        Class c = objc_getClass("CWFInterface");
        if (c) {
            id iface = [[c alloc] init];
            if ([iface respondsToSelector:@selector(activate)]) [iface performSelector:@selector(activate)];
            if ([iface respondsToSelector:@selector(BSSID)]) {
 NSString *cb = [iface performSelector:@selector(BSSID)]; char cm[24];
 if (cb && tl_norm_mac(cb.UTF8String, cm, sizeof(cm))) {
 NSString *ns = [NSString stringWithUTF8String:cm];
 if (![arr containsObject:ns]) [arr addObject:ns];
 }
 }
 if (do_scan && [iface respondsToSelector:sel_registerName("performScanWithParameters:error:")]) {
                Class pc = objc_getClass("CWFScanParameters"); id par = pc ? [[pc alloc] init] : nil; NSError *se = nil;
                id sr = ((id(*)(id,SEL,id,NSError**))objc_msgSend)(iface, sel_registerName("performScanWithParameters:error:"), par, &se);
                for (id it in sr) {
                    if (arr.count >= 12) break;
                    if (![it respondsToSelector:@selector(BSSID)]) continue;
                    NSString *b = [it performSelector:@selector(BSSID)]; char mac[24];
                    if (b && tl_norm_mac(b.UTF8String, mac, sizeof(mac))) {
                        NSString *ns = [NSString stringWithUTF8String:mac];
                        if (![arr containsObject:ns]) [arr addObject:ns];
                    }
                }
            }
            if ([iface respondsToSelector:@selector(cachedScanResults)]) {
                id res = [iface performSelector:@selector(cachedScanResults)];
                for (id it in res) {
                    if (arr.count >= 8) break;
                    if (![it respondsToSelector:@selector(BSSID)]) continue;
                    NSString *b = [it performSelector:@selector(BSSID)]; char mac[24];
                    if (b && tl_norm_mac(b.UTF8String, mac, sizeof(mac))) {
                        NSString *ns = [NSString stringWithUTF8String:mac];
                        if (![arr containsObject:ns]) [arr addObject:ns];
                    }
                }
            }
            if ([iface respondsToSelector:@selector(invalidate)]) [iface performSelector:@selector(invalidate)];
        }
    } @catch (NSException *e) {}
    return arr;
}

static int tl_wloc(NSArray<NSString *> *bssids, double *oLat, double *oLon, double *oAcc) {
    if (!bssids.count) return 0;
    NSMutableData *pb = [NSMutableData data];
    for (NSString *b in bssids) {
        const char *s = b.UTF8String; size_t n = strlen(s); if (n > 24) continue;
        uint8_t h[4] = {0x12, (uint8_t)(n + 2), 0x0A, (uint8_t)n};
        [pb appendBytes:h length:4]; [pb appendBytes:s length:n];
    }
    uint8_t tail[4] = {0x18, 0x00, 0x20, 0x01};
    [pb appendBytes:tail length:4];
    static const uint8_t hdr[] = {
        0,1, 0,5,'e','n','_','U','S', 0,19,'c','o','m','.','a','p','p','l','e','.','l','o','c','a','t','i','o','n','d',
        0,10,'8','.','1','.','1','2','B','4','1','1', 0,0,0,1, 0,0
    };
    NSMutableData *body = [NSMutableData dataWithBytes:hdr length:sizeof(hdr)];
    uint16_t pl = (uint16_t)pb.length; uint8_t lb[2] = {(uint8_t)(pl >> 8), (uint8_t)(pl & 255)};
    [body appendBytes:lb length:2]; [body appendData:pb];
    NSMutableURLRequest *rq = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"https://gs-loc.apple.com/clls/wloc"]];
    rq.HTTPMethod = @"POST"; rq.HTTPBody = body; rq.timeoutInterval = 8.0;
    [rq setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
    [rq setValue:@"locationd/1753.17 CFNetwork/889.9 Darwin/17.2.0" forHTTPHeaderField:@"User-Agent"];
    NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    TLWlocDel *del = [[TLWlocDel alloc] init];
    NSURLSession *sess = [NSURLSession sessionWithConfiguration:cfg delegate:del delegateQueue:nil];
    __block NSData *rd = nil; __block long hc = 0, ec = 0;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    [[sess dataTaskWithRequest:rq completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
        if ([r isKindOfClass:[NSHTTPURLResponse class]]) hc = [(NSHTTPURLResponse *)r statusCode];
 if (e) ec = (long)e.code; if (!e && d.length > 10) rd = d;
        dispatch_semaphore_signal(sem);
    }] resume];
    dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, 9 * NSEC_PER_SEC));
    [sess finishTasksAndInvalidate];
    if (!rd || rd.length <= 10) { tl_log("TULIP WPS: n=%lu http=%ld rd=%lu err=%ld\n", (unsigned long)bssids.count, hc, (unsigned long)rd.length, ec); return 0; }
    const uint8_t *p = (const uint8_t *)rd.bytes + 10; size_t len = rd.length - 10, off = 0;
    double sLat = 0, sLon = 0, sAcc = 0; int cnt = 0;
    while (off < len) {
        uint64_t tag = 0, fl = 0;
        if (!tl_pb_var(p, len, &off, &tag)) break;
        int fn = (int)(tag >> 3), wt = (int)(tag & 7);
        if (fn == 2 && wt == 2 && tl_pb_var(p, len, &off, &fl) && fl <= len - off) {
            size_t end = off + (size_t)fl, o2 = off; off = end;
            while (o2 < end) {
                uint64_t t2 = 0, l2 = 0; if (!tl_pb_var(p, end, &o2, &t2)) break;
                int f2 = (int)(t2 >> 3), w2 = (int)(t2 & 7);
                if (f2 == 2 && w2 == 2 && tl_pb_var(p, end, &o2, &l2) && l2 <= end - o2) {
                    size_t e3 = o2 + (size_t)l2, o3 = o2; o2 = e3;
                    int64_t la = -18000000000LL, lo = -18000000000LL, ac = 45;
                    while (o3 < e3) {
                        uint64_t t3 = 0, v3 = 0; if (!tl_pb_var(p, e3, &o3, &t3)) break;
                        int f3 = (int)(t3 >> 3), w3 = (int)(t3 & 7);
                        if (w3 == 0 && tl_pb_var(p, e3, &o3, &v3)) {
                            if (f3 == 1) la = (int64_t)v3; else if (f3 == 2) lo = (int64_t)v3; else if (f3 == 3) ac = (int64_t)v3;
                        } else tl_pb_skip(p, e3, &o3, w3);
                    }
                    double dla = (double)la * 1e-8, dlo = (double)lo * 1e-8;
                    if (dla > -90.0 && dla < 90.0 && dlo > -180.0 && dlo < 180.0 && (la || lo)) {
                        sLat += dla; sLon += dlo; sAcc += (ac > 10 && ac < 500) ? (double)ac : 45.0; cnt++;
                    }
                } else tl_pb_skip(p, end, &o2, w2);
            }
        } else tl_pb_skip(p, len, &off, wt);
    }
    tl_log("TULIP WPS: n=%lu http=%ld rd=%lu cnt=%d\n", (unsigned long)bssids.count, hc, (unsigned long)rd.length, cnt);
 if (!cnt) return 0;
    *oLat = sLat / cnt; *oLon = sLon / cnt; *oAcc = sAcc / cnt;
    return 1;
}


#define TL_BCACHE "/private/var/db/locationd/tulip_bssid.plist"
static void tl_bcache_save(NSString *b, double la, double lo) {
    if (!b.length) return;
    NSMutableDictionary *d = [NSMutableDictionary dictionaryWithContentsOfFile:@TL_BCACHE] ?: [NSMutableDictionary dictionary];
    d[b] = @{@"la": @(la), @"lo": @(lo)};
    [d writeToFile:@TL_BCACHE atomically:YES];
}
static int tl_bcache_load(NSString *b, double *la, double *lo) {
    if (!b.length) return 0;
    NSDictionary *d = [NSDictionary dictionaryWithContentsOfFile:@TL_BCACHE];
    NSDictionary *e = [d isKindOfClass:[NSDictionary class]] ? d[b] : nil;
    if (![e isKindOfClass:[NSDictionary class]]) return 0;
    *la = [e[@"la"] doubleValue]; *lo = [e[@"lo"] doubleValue];
    return (*la || *lo) ? 1 : 0;
}

static void tl_push(CLSimulationManager **sp, Class cls, int *act,
                    double la, double lo, double al, double ha, double va, double cr, double spd) {
    if (!*sp) {
        *sp = [[cls alloc] init];
        if ([*sp respondsToSelector:@selector(setLocationDeliveryBehavior:)]) (*sp).locationDeliveryBehavior = 2;
        if ([*sp respondsToSelector:@selector(setLocationRepeatBehavior:)]) (*sp).locationRepeatBehavior = 0;
    }
    if (!*sp) return;
    CLLocation *loc = [[CLLocation alloc] initWithCoordinate:CLLocationCoordinate2DMake(la, lo)
        altitude:al horizontalAccuracy:ha verticalAccuracy:va course:cr speed:spd timestamp:[NSDate date]];
    [*sp clearSimulatedLocations]; [*sp appendSimulatedLocation:loc];
    if (!*act) { [*sp startLocationSimulation]; *act = 1; }
    [*sp flush];
}

static void *tl_gps_thread(void *arg) {
    (void)arg; sleep(10);
    Class cls = objc_getClass("CLSimulationManager"); if (!cls) return NULL;
    CLSimulationManager *sim = nil;
    unsigned int last_fix = 0; int act = 0, wps_ok = 0;
    time_t last_hw = 0, last_scan = 0, last_wps = 0;
    NSString *last_bssid = nil;
    for (;;) {
        sleep(1); time_t now = time(NULL);
        char b[224]; size_t sz = sizeof(b) - 1;
        unsigned int run=0,st=0,fix=0,su=0,ss=0,sl=0,snr=0,age=99999;
        long long lat=0,lon=0; int alt=0,hacc=0,vacc=0,spd=0,crs=0;
        int ok = (sysctlbyname("kern.tulip.gps_fix", b, &sz, NULL, 0) == 0);
        if (ok) {
            b[sz] = 0;
            ok = (sscanf(b, "run=%u st=%u fix=%u sv=%u/%u/%u snr=%u lat=%lld lon=%lld alt=%d hacc=%d vacc=%d spd=%d crs=%d age=%u",
                &run,&st,&fix,&su,&ss,&sl,&snr,&lat,&lon,&alt,&hacc,&vacc,&spd,&crs,&age) >= 15);
        }
        @autoreleasepool {
            if (ok && run && fix != last_fix && (lat || lon) && hacc > 0 && hacc <= 500000 && age <= 15000) {
                last_fix = fix; last_hw = now;
                double ha = (double)hacc/100.0; if (ha < 1.0) ha = 5.0;
                double va = (double)vacc/100.0; if (va <= 0.0) va = 10.0;
                static time_t last_cs = 0; if (ha <= 50.0 && now - last_cs >= 30) { NSArray *cb = tl_get_bssids(0); if (cb.count) { tl_bcache_save(cb[0], (double)lat/1e7, (double)lon/1e7); last_cs = now; tl_log("TULIP WPS: cached local AP\n"); } }
                tl_push(&sim, cls, &act, (double)lat/1e7, (double)lon/1e7, (double)alt/100.0,
                    ha, va, (double)crs/100.0, spd > 0 ? (double)spd/100.0 : 0.0);
                continue;
            }
            if (now - last_hw < 15 || now - last_scan < 5) continue;
            last_scan = now;
            NSArray<NSString *> *bs = tl_get_bssids(!wps_ok);
            if (!bs.count) { static int zc=0; if ((zc++ % 12)==0) tl_log("TULIP WPS: n=0 (no bssid)\n");
                if (act && !run && sim) { [sim stopLocationSimulation]; [sim clearSimulatedLocations]; [sim flush]; act = 0; last_bssid = nil; }
                continue;
            }
            int chg = !last_bssid || ![bs[0] isEqualToString:last_bssid];
            if (chg || (now - last_wps) >= (wps_ok ? 60 : 20)) {
                double wl=0, wn=0, wa=45.0; last_wps = now;
                if (tl_wloc(bs, &wl, &wn, &wa)) {
                    last_bssid = bs[0]; wps_ok = 1;
                    tl_push(&sim, cls, &act, wl, wn, 0.0, wa, 20.0, -1.0, 0.0);
                } else if (tl_bcache_load(bs[0], &wl, &wn)) { last_bssid = bs[0]; wps_ok = 1; tl_log("TULIP WPS: local-cache ok\n"); tl_push(&sim, cls, &act, wl, wn, 0.0, 30.0, 15.0, -1.0, 0.0); } else wps_ok = 0;
            }
        }
    }
}
__attribute__((constructor)) static void tl_gps_init(void) {
    const char *p = getprogname();
    if (!p || strcmp(p, "locationd") != 0) return;
    pthread_t th; pthread_attr_t a; pthread_attr_init(&a);
    pthread_attr_setdetachstate(&a, PTHREAD_CREATE_DETACHED);
    pthread_create(&th, &a, tl_gps_thread, NULL);
    pthread_attr_destroy(&a);
}
