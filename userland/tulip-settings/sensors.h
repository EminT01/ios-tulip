#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <sys/sysctl.h>
#import <mach/mach.h>
#import <arpa/inet.h>
#import <sys/socket.h>
typedef struct { int ma, mv, pct, cap, des, chg; double w, c; BOOL ok; } BattInfo;
static BOOL sysGetI(const char *k, int *o) { size_t l = sizeof(*o); return sysctlbyname(k, o, &l, NULL, 0) == 0; }
static BOOL sysSetI(const char *k, int v) { return sysctlbyname(k, NULL, NULL, &v, sizeof(v)) == 0; }
static NSString *sysGetS(const char *k) {
    size_t l = 0; if (sysctlbyname(k, NULL, &l, NULL, 0) || !l) return nil;
    if (l > 32768) l = 32768;
    NSMutableData *d = [NSMutableData dataWithLength:l + 1];
    if (sysctlbyname(k, d.mutableBytes, &l, NULL, 0)) return nil;
    return [NSString stringWithUTF8String:d.bytes] ?: @"";
}
static int freeRamMB(void) {
    vm_statistics64_data_t v; mach_msg_type_number_t c = HOST_VM_INFO64_COUNT;
    if (host_statistics64(mach_host_self(), HOST_VM_INFO64, (host_info64_t)&v, &c)) return 0;
    return (int)(((uint64_t)(v.free_count + v.inactive_count) * vm_page_size) >> 20);
}
static BOOL probeSapd(void) {
    int fd = socket(AF_INET, SOCK_STREAM, 0); if (fd < 0) return NO;
    struct timeval tv = {0, 150000};
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));
    struct sockaddr_in a = {0}; a.sin_family = AF_INET;
    a.sin_port = htons(8099); a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    BOOL ok = connect(fd, (struct sockaddr *)&a, sizeof(a)) == 0;
    close(fd); return ok;
}
static BattInfo readBatt(void) {
    BattInfo b = {0};
    static void *h; static CFMutableDictionaryRef (*m)(const char *);
    static uint32_t (*g)(uint32_t, CFDictionaryRef);
    static int (*p)(uint32_t, CFMutableDictionaryRef *, CFAllocatorRef, uint32_t), (*r)(uint32_t);
    if (!h && (h = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY))) {
        m=dlsym(h,"IOServiceMatching"); g=dlsym(h,"IOServiceGetMatchingService");
        p=dlsym(h,"IORegistryEntryCreateCFProperties"); r=dlsym(h,"IOObjectRelease");
    }
    if (!m||!g||!p||!r) return b;
    uint32_t s = g(0, m("SweetBattery")); if (!s) s = g(0, m("IOPMPowerSource"));
    if (!s) return b;
    CFMutableDictionaryRef cf = NULL;
    if (p(s, &cf, kCFAllocatorDefault, 0) == 0 && cf) {
        NSDictionary *d = CFBridgingRelease(cf); b.ok = YES;
        b.ma = (int32_t)[d[@"InstantAmperage"] unsignedIntValue];
        b.mv = [d[@"Voltage"] intValue] ?: 3850;
        b.c = [d[@"Temperature"] intValue] / 100.0;
        b.pct = [d[@"SweetBatteryPercent"] intValue] ?: [d[@"CurrentCapacity"] intValue];
        b.cap = [d[@"AppleRawCurrentCapacity"] intValue]; b.des = [d[@"DesignCapacity"] intValue];
        b.chg = [d[@"AppleRawExternalConnected"] boolValue] || [d[@"ExternalConnected"] boolValue];
        b.w = (double)b.ma * (double)b.mv / 1e6;
    }
    r(s); return b;
}
static NSString *latestCrash(void) {
    NSString *d=@"/var/mobile/Library/Logs/CrashReporter", *best=nil;
    NSFileManager *fm=NSFileManager.defaultManager; NSDate *bd=nil;
    for (NSString *f in [fm contentsOfDirectoryAtPath:d error:nil]) {
        if (![f hasSuffix:@".ips"]&&![f hasSuffix:@".log"]) continue;
        NSDate *t=[fm attributesOfItemAtPath:[d stringByAppendingPathComponent:f] error:nil].fileModificationDate;
        if (!bd||[t compare:bd]==NSOrderedDescending) { bd=t; best=f; }
    }
    if (!best) return @"Crash log yok.";
    NSString *s=[NSString stringWithContentsOfFile:[d stringByAppendingPathComponent:best] encoding:NSUTF8StringEncoding error:nil]?:@"";
    return [NSString stringWithFormat:@"=== %@ ===\n%@",best,s.length>5000?[s substringToIndex:5000]:s];
}
