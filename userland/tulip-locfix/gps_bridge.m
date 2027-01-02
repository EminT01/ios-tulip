#import <Foundation/Foundation.h>
#import <CoreLocation/CoreLocation.h>
#import <objc/runtime.h>
#include <pthread.h>
#include <stdio.h>
#include <string.h>
#include <sys/sysctl.h>
#include <unistd.h>

@interface CLSimulationManager : NSObject
- (void)clearSimulatedLocations;
- (void)appendSimulatedLocation:(CLLocation *)location;
- (void)startLocationSimulation;
- (void)stopLocationSimulation;
- (void)flush;
@property (assign, nonatomic) uint8_t locationDeliveryBehavior;
@property (assign, nonatomic) uint8_t locationRepeatBehavior;
@end

static void *tl_gps_thread(void *arg) {
    (void)arg;
    sleep(10);
    Class simCls = objc_getClass("CLSimulationManager");
    if (!simCls) return NULL;
    CLSimulationManager *sim = nil;
    unsigned int last_fix = 0;
    int active = 0;
    for (;;) {
        sleep(1);
        char b[224]; size_t sz = sizeof(b) - 1;
        if (sysctlbyname("kern.tulip.gps_fix", b, &sz, NULL, 0) != 0) continue;
        b[sz] = 0;
        unsigned int run=0, st=0, fix=0, su=0, ss=0, sl=0, snr=0, age=0;
        long long lat=0, lon=0;
        int alt=0, hacc=0, vacc=0, spd=0, crs=0;
        if (sscanf(b, "run=%u st=%u fix=%u sv=%u/%u/%u snr=%u lat=%lld lon=%lld alt=%d hacc=%d vacc=%d spd=%d crs=%d age=%u",
            &run,&st,&fix,&su,&ss,&sl,&snr,&lat,&lon,&alt,&hacc,&vacc,&spd,&crs,&age) < 15) continue;
        @autoreleasepool {
            if (!run) {
                if (active && sim) {
                    [sim stopLocationSimulation]; [sim clearSimulatedLocations]; [sim flush];
                    active = 0;
                }
                continue;
            }
            if (fix == last_fix || (!lat && !lon) || hacc <= 0 || hacc > 500000 || age > 15000) continue;
            last_fix = fix;
            if (!sim) {
                sim = [[simCls alloc] init];
                if ([sim respondsToSelector:@selector(setLocationDeliveryBehavior:)]) sim.locationDeliveryBehavior = 2;
                if ([sim respondsToSelector:@selector(setLocationRepeatBehavior:)]) sim.locationRepeatBehavior = 0;
            }
            if (!sim) continue;
            CLLocationCoordinate2D c = CLLocationCoordinate2DMake((double)lat / 1e7, (double)lon / 1e7);
            double ha = (double)hacc / 100.0; if (ha < 1.0) ha = 5.0;
            double va = (double)vacc / 100.0; if (va <= 0.0) va = 10.0;
            double sp = (double)spd / 100.0; if (sp < 0.0) sp = 0.0;
            CLLocation *loc = [[CLLocation alloc] initWithCoordinate:c altitude:(double)alt/100.0
                horizontalAccuracy:ha verticalAccuracy:va course:(double)crs/100.0 speed:sp timestamp:[NSDate date]];
            [sim clearSimulatedLocations]; [sim appendSimulatedLocation:loc];
            if (!active) { [sim startLocationSimulation]; active = 1; }
            [sim flush];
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
