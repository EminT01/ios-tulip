#import <mach/mach.h>
#import <mach/mach_time.h>
typedef struct { uint64_t vs,rs,tu,ts,thu,ths; int32_t x[12]; } MyPti;
static int gCorePct[8], gCoreOn[8];
static void readCpuLoad(int *tot, int *gold, int *silv) {
    static uint32_t p[8][4]; static BOOL in;
    natural_t nc=0; processor_info_array_t inf=NULL; mach_msg_type_number_t cnt=0;
    if (host_processor_info(mach_host_self(),PROCESSOR_CPU_LOAD_INFO,&nc,&inf,&cnt)) return;
    if (nc>8) nc=8; uint64_t tb=0,tt=0,gb=0,gt=0,sb=0,st=0;
    for (natural_t i=0;i<nc;i++) {
        uint32_t *c=(uint32_t*)inf+i*CPU_STATE_MAX;
        if (in){uint64_t b=(c[0]-p[i][0])+(c[1]-p[i][1])+(c[3]-p[i][3]),t=b+(c[2]-p[i][2]);
            gCoreOn[i]=(t>0); gCorePct[i]=t?(int)(b*100/t):0; tb+=b;tt+=t; if(i<4){gb+=b;gt+=t;}else{sb+=b;st+=t;}}
        memcpy(p[i],c,16);
    }
    vm_deallocate(mach_task_self(),(vm_address_t)inf,cnt*sizeof(integer_t)); in=YES;
    if(tt)*tot=(int)(tb*100/tt); if(gt)*gold=(int)(gb*100/gt); if(st)*silv=(int)(sb*100/st);
}
static NSString *readTopProcs(void) {
    static int (*lp)(uint32_t,uint32_t,void*,int), (*pi)(int,int,uint64_t,void*,int), (*pn)(int,void*,uint32_t);
    static NSMutableDictionary *prev; static uint64_t lastT; static mach_timebase_info_data_t tb;
    if (!lp) { lp=dlsym(RTLD_DEFAULT,"proc_listpids"); pi=dlsym(RTLD_DEFAULT,"proc_pidinfo");
        pn=dlsym(RTLD_DEFAULT,"proc_name"); prev=[NSMutableDictionary new]; mach_timebase_info(&tb); }
    if (!lp||!pi||!pn) return @"proc API yok";
    uint64_t now=mach_absolute_time(); double dt=lastT?(double)(now-lastT)*tb.numer/tb.denom/1e9:1.0; lastT=now;
    if (dt<0.2) dt=0.2;
    int pids[512]; int n=lp(1,0,pids,sizeof(pids))/4;
    NSMutableArray *rows=[NSMutableArray new]; NSMutableDictionary *cur=[NSMutableDictionary new];
    for (int i=0;i<n;i++) {
        MyPti t={0}; if (pi(pids[i],4,0,&t,sizeof(t))<=0) continue;
        uint64_t tot=t.tu+t.ts; NSNumber *k=@(pids[i]); cur[k]=@(tot);
        NSNumber *ov=prev[k]; if (!ov) continue;
        uint64_t d=tot>ov.unsignedLongLongValue?tot-ov.unsignedLongLongValue:0;
        double pct=(double)d*tb.numer/tb.denom/1e9/dt*100.0;
        char nm[64]={0}; pn(pids[i],nm,sizeof(nm));
        if (nm[0]) [rows addObject:@{@"n":@(nm),@"p":@(pct),@"m":@(t.rs>>20)}];
    }
    prev=cur;
    [rows sortUsingComparator:^NSComparisonResult(NSDictionary *a,NSDictionary *b){return [b[@"p"] compare:a[@"p"]];}];
    NSMutableString *o=[NSMutableString new];
    for (NSUInteger i=0;i<MIN(rows.count,6u);i++) {
        NSDictionary *r=rows[i];
        [o appendFormat:@"%-18s %5.1f%%  %3d MB\n",[r[@"n"] UTF8String],[r[@"p"] doubleValue],[r[@"m"] intValue]];
    }
    return o.length?o:@"Olculuyor...";
}
