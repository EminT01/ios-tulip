#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "sensors.h"
#define RGB(r,g,b) [UIColor colorWithRed:(r)/255.0 green:(g)/255.0 blue:(b)/255.0 alpha:1]
@interface GraphView : UIView { double ma[60], tmp[60]; int n; BOOL chg; }
- (void)pushMA:(double)m temp:(double)t chg:(BOOL)c;
@end
@implementation GraphView
- (void)pushMA:(double)m temp:(double)t chg:(BOOL)c {
    if (n < 60) { ma[n]=m; tmp[n]=t; n++; }
    else { memmove(ma,ma+1,59*sizeof(double)); memmove(tmp,tmp+1,59*sizeof(double)); ma[59]=m; tmp[59]=t; }
    chg = c; [self setNeedsDisplay];
}
- (void)drawRect:(CGRect)r {
    CGContextRef c=UIGraphicsGetCurrentContext(); CGFloat w=r.size.width, h=r.size.height;
    [RGB(16,16,22) setFill]; CGContextFillRect(c,r);
    [[UIColor colorWithWhite:1 alpha:0.08] setStroke]; CGContextSetLineWidth(c,0.5);
    for (int i=1;i<4;i++){CGContextMoveToPoint(c,0,h*i/4);CGContextAddLineToPoint(c,w,h*i/4);}
    CGContextStrokePath(c);
    if (n<2) return;
    double mx=400; for(int i=0;i<n;i++) if(fabs(ma[i])>mx) mx=fabs(ma[i]);
    UIColor *mc=chg?RGB(255,179,64):RGB(48,209,88);
    CGContextSetLineWidth(c,2); [mc setStroke];
    for(int i=0;i<n;i++){CGFloat x=w*i/59.0,y=h-8-(h-24)*(fabs(ma[i])/mx);
        if(!i)CGContextMoveToPoint(c,x,y);else CGContextAddLineToPoint(c,x,y);}
    CGContextStrokePath(c);
    CGContextSetLineWidth(c,1.6); [RGB(255,69,58) setStroke];
    for(int i=0;i<n;i++){double t=fmin(fmax((tmp[i]-20)/35.0,0),1);
        CGFloat x=w*i/59.0,y=h-8-(h-24)*t;
        if(!i)CGContextMoveToPoint(c,x,y);else CGContextAddLineToPoint(c,x,y);}
    CGContextStrokePath(c);
    UIFont *f=[UIFont monospacedSystemFontOfSize:10 weight:UIFontWeightSemibold];
    [[NSString stringWithFormat:@"%+.0f mA (max %.0f)",ma[n-1],mx] drawAtPoint:CGPointMake(8,4) withAttributes:@{NSFontAttributeName:f,NSForegroundColorAttributeName:mc}];
    [[NSString stringWithFormat:@"%.1f C",tmp[n-1]] drawAtPoint:CGPointMake(w-46,4) withAttributes:@{NSFontAttributeName:f,NSForegroundColorAttributeName:RGB(255,69,58)}];
}
@end
#import "top.h"
#import "cell.h"
@interface VC : UIViewController
@property UILabel *pwrL,*subL,*cpuL,*gpuL,*topL,*kBadge,*sysL;
@property UIProgressView *gBar,*sBar,*gpuBar;
@property GraphView *gr;
@property UISegmentedControl *cpuS,*gpuS,*uvS,*logS,*chgS,*idleS,*p2S;
@property UISwitch *capSw,*teleSw,*gpsSw;
@property UITextView *logV;
@property UILabel *fpsL,*pwrActL,*chgL,*idleL,*p2L,*cellL,*gpsL;
@property NSArray *cLbls,*cBars;
@property UISwitch *benchSw;
@property UIView *bTrk,*bDot;
@property CADisplayLink *dl;
@property CFTimeInterval fT0;
@property int fCnt;
@property double fMin,fMax,bX,bDir;
@end
@implementation VC
- (UIStackView*)card:(NSString*)t in:(UIStackView*)p {
    UIView *v=[UIView new]; v.backgroundColor=RGB(22,22,28); v.layer.cornerRadius=14;
    UIStackView *s=[UIStackView new]; s.axis=1; s.spacing=7;
    s.translatesAutoresizingMaskIntoConstraints=NO; [v addSubview:s];
    [NSLayoutConstraint activateConstraints:@[
        [s.topAnchor constraintEqualToAnchor:v.topAnchor constant:11],
        [s.bottomAnchor constraintEqualToAnchor:v.bottomAnchor constant:-11],
        [s.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:13],
        [s.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-13]]];
    UILabel *h=[UILabel new]; h.text=t; h.textColor=RGB(100,210,255);
    h.font=[UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightBold];
    [s addArrangedSubview:h]; [p addArrangedSubview:v]; return s;
}
- (UILabel*)lbl:(CGFloat)sz c:(UIColor*)cl {
    UILabel *l=[UILabel new]; l.numberOfLines=0; l.textColor=cl;
    l.font=[UIFont monospacedSystemFontOfSize:sz weight:UIFontWeightMedium]; return l;
}
- (UIProgressView*)bar:(UIColor*)cl {
    UIProgressView *b=[[UIProgressView alloc] initWithProgressViewStyle:0];
    b.progressTintColor=cl; b.trackTintColor=RGB(40,40,50); return b;
}
- (UIView*)swRow:(NSString*)t sw:(UISwitch*)sw {
    UIStackView *r=[[UIStackView alloc] initWithArrangedSubviews:@[[self lbl:12 c:UIColor.whiteColor],sw]];
    ((UILabel*)r.arrangedSubviews[0]).text=t; r.alignment=UIStackViewAlignmentCenter; return r;
}
- (void)viewDidLoad {
    [super viewDidLoad]; self.view.backgroundColor=RGB(10,10,14);
    UIApplication.sharedApplication.idleTimerDisabled=YES;
    UIScrollView *sc=[UIScrollView new]; sc.translatesAutoresizingMaskIntoConstraints=NO; [self.view addSubview:sc];
    UIStackView *st=[UIStackView new]; st.axis=1; st.spacing=10; st.translatesAutoresizingMaskIntoConstraints=NO; [sc addSubview:st];
    UILayoutGuide *g=self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [sc.topAnchor constraintEqualToAnchor:g.topAnchor],[sc.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [sc.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],[sc.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [st.topAnchor constraintEqualToAnchor:sc.topAnchor constant:8],[st.bottomAnchor constraintEqualToAnchor:sc.bottomAnchor constant:-20],
        [st.leadingAnchor constraintEqualToAnchor:sc.leadingAnchor constant:12],[st.trailingAnchor constraintEqualToAnchor:sc.trailingAnchor constant:-12],
        [st.widthAnchor constraintEqualToAnchor:sc.widthAnchor constant:-24]]];
    UILabel *hd=[self lbl:20 c:UIColor.whiteColor]; hd.text=@"TulipSettings  SDM636"; [st addArrangedSubview:hd];
    UIStackView *c1=[self card:@"GUC & TERMAL TELEMETRI" in:st];
    self.pwrL=[self lbl:15 c:RGB(48,209,88)]; self.subL=[self lbl:11 c:RGB(185,185,195)];
    self.gr=[GraphView new]; self.gr.layer.cornerRadius=8; self.gr.clipsToBounds=YES;
    [self.gr.heightAnchor constraintEqualToConstant:110].active=YES;
    for (id v in @[self.pwrL,self.subL,self.gr]) [c1 addArrangedSubview:v];
    UIStackView *c3=[self card:@"TOP CPU ISLEMLERI" in:st];
    self.topL=[self lbl:11 c:RGB(220,225,235)]; self.topL.text=@"Olculuyor...";
    [c3 addArrangedSubview:self.topL];
    UIStackView *c2=[self card:@"CPU / GPU KOKPIT" in:st];
    self.cpuL=[self lbl:12 c:UIColor.whiteColor]; self.gpuL=[self lbl:12 c:RGB(185,185,195)];
    self.gBar=[self bar:RGB(255,159,10)]; self.sBar=[self bar:RGB(48,209,88)]; self.gpuBar=[self bar:RGB(100,210,255)];
    for (id v in @[self.cpuL,self.gBar,self.sBar,self.gpuL,self.gpuBar]) [c2 addArrangedSubview:v];
    NSMutableArray *cLa=[NSMutableArray new],*cBa=[NSMutableArray new]; UIStackView *gC=[UIStackView new],*sC=[UIStackView new]; gC.axis=sC.axis=1; gC.spacing=sC.spacing=3;
    for(int i=0;i<8;i++){id l=[self lbl:10 c:RGB(185,185,195)],b=[self bar:i<4?RGB(255,159,10):RGB(48,209,88)]; [cLa addObject:l]; [cBa addObject:b]; [(i<4?gC:sC) addArrangedSubview:l]; [(i<4?gC:sC) addArrangedSubview:b];}
    UIStackView *cGr=[[UIStackView alloc] initWithArrangedSubviews:@[gC,sC]]; cGr.spacing=10; cGr.distribution=1; self.cLbls=cLa; self.cBars=cBa; [c2 addArrangedSubview:cGr];
    UIStackView *cB=[self card:@"EKRAN HZ & FPS BENCH" in:st];
    self.fpsL=[self lbl:12 c:RGB(100,210,255)]; self.fpsL.text=@"HW: -- Hz | Bench kapali";
    self.bTrk=[UIView new]; self.bTrk.backgroundColor=RGB(14,14,20); self.bTrk.layer.cornerRadius=6;
    [self.bTrk.heightAnchor constraintEqualToConstant:16].active=YES;
    self.bDot=[[UIView alloc]initWithFrame:CGRectMake(2,2,28,12)]; self.bDot.backgroundColor=RGB(48,209,88);
    self.bDot.layer.cornerRadius=5; [self.bTrk addSubview:self.bDot]; self.bDir=1;
    self.benchSw=[UISwitch new]; [self.benchSw addTarget:self action:@selector(onBench:) forControlEvents:4096];
    for(id v in @[self.fpsL,self.bTrk,[self swRow:@"Canli FPS Bench (VSync)" sw:self.benchSw]])[cB addArrangedSubview:v];
    UIStackView *cP=[self card:@"GUC, SYNC & KURTARMA" in:st];
    self.pwrActL=[self lbl:11 c:RGB(185,185,195)]; self.pwrActL.text=@"Her islem oncesi rootfs sync + eMMC flush";
    UIStackView *r1=[[UIStackView alloc]initWithArrangedSubviews:@[[self pB:@"Sync" t:1 c:RGB(48,209,88)],[self pB:@"Soft Reboot" t:6 c:RGB(255,159,10)],[self pB:@"Wi-Fi/Modem" t:7 c:RGB(100,210,255)]]];
    UIStackView *r2=[[UIStackView alloc]initWithArrangedSubviews:@[[self pB:@"Reboot" t:2 c:RGB(10,132,255)],[self pB:@"Fastboot" t:3 c:RGB(191,90,242)],[self pB:@"TWRP" t:4 c:RGB(48,176,199)],[self pB:@"Kapat" t:5 c:RGB(255,69,58)]]];
    for(UIStackView *r in @[r1,r2]){r.spacing=6; r.distribution=1;}
    for(id v in @[self.pwrActL,r1,r2])[cP addArrangedSubview:v];
 UIStackView *c4g=[self card:@"4G / LTE MODEM" in:st];
 self.cellL=[self lbl:10.5 c:RGB(100,210,255)];
 NSArray *b1=@[[self cB:@"4G Ac" t:1],[self cB:@"Data/Retry" t:2],[self cB:@"Kapat" t:0]];
 NSArray *b2=@[[self cB:@"IPA" t:10],[self cB:@"APN" t:99],[self cB:@"4G Log" t:98]];
 UIStackView *m1=[[UIStackView alloc]initWithArrangedSubviews:b1],*m2=[[UIStackView alloc]initWithArrangedSubviews:b2];
 m1.spacing=m2.spacing=6;m1.distribution=m2.distribution=1;
 for(id v in @[self.cellL,m1,m2])[c4g addArrangedSubview:v];
    UIStackView *cCh=[self card:@"HIZLI SARJ (PM660)" in:st];
    self.chgL=[self lbl:11 c:RGB(100,210,255)]; self.chgL.numberOfLines=0;
    self.chgS=[[UISegmentedControl alloc] initWithItems:@[@"500mA",@"Oto 3.5A",@"Zorla 3.5A"]];
    [self.chgS addTarget:self action:@selector(onCtrl:) forControlEvents:4096];
    for(id v in @[self.chgL,self.chgS])[cCh addArrangedSubview:v];
    UIStackView *cId=[self card:@"PSCI IDLE (2033) + PHASE 2 (2047)" in:st];
    self.idleL=[self lbl:11 c:RGB(48,209,88)]; self.idleL.numberOfLines=0;
    self.idleS=[[UISegmentedControl alloc] initWithItems:@[@"WFI",@"Ekran Kapali",@"Her Zaman"]];
    [self.idleS addTarget:self action:@selector(onCtrl:) forControlEvents:4096];
    self.p2L=[self lbl:11 c:RGB(100,210,255)]; self.p2L.numberOfLines=0;
    self.p2S=[[UISegmentedControl alloc] initWithItems:@[@"P2 Kapali",@"P2 Gold",@"P2 6-Core"]];
    [self.p2S addTarget:self action:@selector(onCtrl:) forControlEvents:4096];
    for(id v in @[self.idleL,self.idleS,self.p2L,self.p2S])[cId addArrangedSubview:v];
    UIStackView *c4=[self card:@"CANLI KERNEL KONTROL (kern.tulip)" in:st];
    self.kBadge=[self lbl:11 c:RGB(255,214,10)];
    self.cpuS=[[UISegmentedControl alloc] initWithItems:@[@"Stok 1.8G",@"Dengeli",@"OC 2.46G"]];
    self.gpuS=[[UISegmentedControl alloc] initWithItems:@[@"430",@"465",@"510",@"588",@"647"]];
    self.uvS=[[UISegmentedControl alloc] initWithItems:@[@"uV 640",@"600",@"572 mV"]];
    self.capSw=[UISwitch new]; self.teleSw=[UISwitch new]; self.gpsSw=[UISwitch new]; self.gpsL=[self lbl:11 c:RGB(100,210,255)]; self.gpsL.numberOfLines=0;
    for (UIControl *x in @[self.cpuS,self.gpuS,self.uvS,self.capSw,self.teleSw,self.gpsSw])
        [x addTarget:self action:@selector(onCtrl:) forControlEvents:UIControlEventValueChanged];
    for (id v in @[self.kBadge,self.cpuS,self.gpuS,self.uvS,
        [self swRow:@"Ekran Kapali 300MHz Cap" sw:self.capSw],
        [self swRow:@"Kamera Tele/Portre (lv_cam_tele)" sw:self.teleSw],[self swRow:@"Donanimsal GPS (QMI LOC)" sw:self.gpsSw],self.gpsL]) [c4 addArrangedSubview:v];
    UIStackView *c5=[self card:@"SISTEM / MODEM & SWEETLOG" in:st];
    self.sysL=[self lbl:11 c:RGB(185,185,195)]; [c5 addArrangedSubview:self.sysL];
    self.logS=[[UISegmentedControl alloc] initWithItems:@[@"SWEETLOG",@"Crash Log",@"4G Log"]];
    self.logS.selectedSegmentIndex=1; [self.logS addTarget:self action:@selector(reloadLog) forControlEvents:4096];
    UIButton *rb=[UIButton buttonWithType:1],*cb=[UIButton buttonWithType:1];
    [rb setTitle:@"Yenile" forState:0]; [rb addTarget:self action:@selector(reloadLog) forControlEvents:64];
    [cb setTitle:@"Kopyala" forState:0]; [cb addTarget:self action:@selector(copyLog) forControlEvents:64];
    UIStackView *br=[[UIStackView alloc] initWithArrangedSubviews:@[self.logS,rb,cb]]; br.spacing=6;
    UITextView *lv=[UITextView new]; lv.editable=NO; lv.backgroundColor=RGB(10,10,14); lv.layer.cornerRadius=8;
    lv.textColor=RGB(205,215,225); lv.font=[UIFont monospacedSystemFontOfSize:10.5 weight:0];
    [lv.heightAnchor constraintEqualToConstant:210].active=YES; self.logV=lv;
    [c5 addArrangedSubview:br]; [c5 addArrangedSubview:lv];
    [self syncCtrl]; [self reloadLog]; [self tick];
    [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(tick) userInfo:nil repeats:YES];
}
- (void)syncCtrl {
    int v=0; BOOL ok=sysGetI("kern.tulip.cpu_profile",&v);
    self.kBadge.text=ok?@"Canli sysctl aktif (2024 kernel)":@"2024 kernel bekleniyor (sensor+top CPU aktif)";
    self.kBadge.textColor=ok?RGB(48,209,88):RGB(255,214,10);
    for (UIControl *x in @[self.cpuS,self.gpuS,self.uvS,self.capSw,self.teleSw,self.gpsSw]) x.enabled=ok;
    if (!ok) return;
    self.cpuS.selectedSegmentIndex=v>=0&&v<3?v:2;
    if (sysGetI("kern.tulip.gpu_hi",&v)) self.gpuS.selectedSegmentIndex=v>=620?4:v>=550?3:v>=490?2:v>=450?1:0;
    if (sysGetI("kern.tulip.off_uv_mv",&v)) self.uvS.selectedSegmentIndex=v<=585?2:v<=620?1:0;
    if (sysGetI("kern.tulip.off_cap",&v)) self.capSw.on=v!=0;
    if (sysGetI("kern.tulip.cam_tele",&v)) self.teleSw.on=v!=0;
    if (sysGetI("kern.tulip.fast_chg",&v) && v>=0 && v<=2) self.chgS.selectedSegmentIndex=v;
    if (sysGetI("kern.tulip.idle_pc",&v) && v>=0 && v<=2) self.idleS.selectedSegmentIndex=v;
    { char is[160]=""; size_t il=159; self.idleL.text=(!sysctlbyname("kern.tulip.idle_state",is,&il,NULL,0))?@(is):@"2033 gerekli"; }
    if (sysGetI("kern.tulip.psci_off",&v)) self.p2S.selectedSegmentIndex=(v>=3)?2:(v>=1)?1:0;
    { char ps[128]=""; size_t pl=127; self.p2L.text=(!sysctlbyname("kern.tulip.p2_state",ps,&pl,NULL,0))?@(ps):@"2047 gerekli"; }
    { char cs[160]=""; size_t cl=159; self.chgL.text=(!sysctlbyname("kern.tulip.chg_state",cs,&cl,NULL,0))?@(cs):@"2031 gerekli"; }
    if (sysGetI("kern.tulip.gps_ctl",&v)) self.gpsSw.on=(v!=0); self.gpsL.text=gpsStateText();
}
static NSString *gpsStateText(void){
    char b[224]=""; size_t sz=sizeof(b)-1;
    if(sysctlbyname("kern.tulip.gps_fix",b,&sz,NULL,0)!=0) return @"2049 kernel gerekli";
    unsigned r=0,st=0,fx=0,su=0,ss=0,sl=0,sn=0,ag=0; long long la=0,lo=0; int al=0,ha=0,va=0,sp=0,cr=0;
    sscanf(b,"run=%u st=%u fix=%u sv=%u/%u/%u snr=%u lat=%lld lon=%lld alt=%d hacc=%d vacc=%d spd=%d crs=%d age=%u",&r,&st,&fx,&su,&ss,&sl,&sn,&la,&lo,&al,&ha,&va,&sp,&cr,&ag);
    return r ? [NSString stringWithFormat:@"GPS: ACIK | Uydu %u/%u | %.1f dB | Fix #%u (+-%dm)",su,sl,sn/10.0,fx,ha/100] : [NSString stringWithFormat:@"GPS: KAPALI | Fix #%u",fx];
}
extern void sync(void);
- (UIButton*)pB:(NSString*)t t:(int)g c:(UIColor*)c{
 UIButton *b=[UIButton buttonWithType:1]; [b setTitle:t forState:0]; b.tag=g;
 b.backgroundColor=[c colorWithAlphaComponent:.2]; [b setTitleColor:c forState:0];
 b.titleLabel.font=[UIFont boldSystemFontOfSize:11]; b.layer.cornerRadius=8;
 [b.heightAnchor constraintEqualToConstant:34].active=YES;
 [b addTarget:self action:@selector(onPwr:) forControlEvents:64]; return b;}
- (void)onPwr:(UIButton*)b{
 int a=(int)b.tag; NSString *n=b.currentTitle;
 void(^go)(void)=^{sync(); BOOL ok=sysSetI("kern.tulip.power_action",a);
  self.pwrActL.text=ok?[NSString stringWithFormat:@"%@ OK",n]:@"2029 kernel gerekli";};
 if(a==1){go();return;}
 UIAlertController *al=[UIAlertController alertControllerWithTitle:n message:@"Sync + eMMC flush yapilacak?" preferredStyle:1];
 [al addAction:[UIAlertAction actionWithTitle:@"Iptal" style:1 handler:nil]];
 [al addAction:[UIAlertAction actionWithTitle:@"Devam" style:2 handler:^(id _){go();}]];
 [self presentViewController:al animated:YES completion:nil];}
- (void)onCtrl:(id)s {
    static const int g[]={430,465,510,588,647}, u[]={640,600,572};
    if (s==self.cpuS) sysSetI("kern.tulip.cpu_profile",(int)self.cpuS.selectedSegmentIndex);
    if (s==self.gpuS) sysSetI("kern.tulip.gpu_hi",g[self.gpuS.selectedSegmentIndex]);
    if (s==self.uvS) sysSetI("kern.tulip.off_uv_mv",u[self.uvS.selectedSegmentIndex]);
    if (s==self.capSw) sysSetI("kern.tulip.off_cap",self.capSw.on?1:0);
    if (s==self.idleS) { sysSetI("kern.tulip.idle_pc",(int)self.idleS.selectedSegmentIndex); }
    if (s==self.p2S) { static const int pm[]={0,1,3}; sysSetI("kern.tulip.psci_off",pm[self.p2S.selectedSegmentIndex]); char ps[128]=""; size_t pl=127; if(!sysctlbyname("kern.tulip.p2_state",ps,&pl,NULL,0)) self.p2L.text=@(ps); }
        self.gpsL.text=gpsStateText();
    if (s==self.chgS) { sysSetI("kern.tulip.fast_chg",(int)self.chgS.selectedSegmentIndex); char cs[160]=""; size_t cl=159; if(!sysctlbyname("kern.tulip.chg_state",cs,&cl,NULL,0)) self.chgL.text=@(cs); }
    self.cellL.text=cellStateText();
    if (s==self.teleSw) sysSetI("kern.tulip.cam_tele",self.teleSw.on?1:0);
    if (s==self.gpsSw) { sysSetI("kern.tulip.gps_ctl",self.gpsSw.on?1:0); self.gpsL.text=gpsStateText(); }
}
- (void)onBench:(UISwitch*)sw {
    [self.dl invalidate]; self.dl=nil; self.fCnt=0; self.fT0=0; self.fMin=999; self.fMax=0;
    if (!sw.on) { [self tick]; return; }
    self.dl=[CADisplayLink displayLinkWithTarget:self selector:@selector(onF:)];
    if(@available(iOS 15,*)) self.dl.preferredFrameRateRange=CAFrameRateRangeMake(60,120,120);
    [self.dl addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}
- (void)onF:(CADisplayLink*)d {
    CGFloat mx=MAX(4,self.bTrk.bounds.size.width-30);
    self.bX+=self.bDir*4; if(self.bX>=mx){self.bX=mx;self.bDir=-1;} else if(self.bX<=2){self.bX=2;self.bDir=1;}
    self.bDot.frame=CGRectMake(self.bX,2,28,12);
    if (!self.fT0) { self.fT0=d.timestamp; return; }
    self.fCnt++; double dt=d.timestamp-self.fT0;
    if (dt>=0.5) {
        double fps=self.fCnt/dt; int hz=60; sysGetI("kern.tulip.disp_hz",&hz);
        if(fps<self.fMin)self.fMin=fps; if(fps>self.fMax)self.fMax=fps;
        self.fpsL.text=[NSString stringWithFormat:@"HW: %d Hz | %.1f FPS (%.1f ms) [%.0f-%.0f]",hz,fps,1000.0/fps,self.fMin,self.fMax];
        self.fT0=d.timestamp; self.fCnt=0;
    }
}
- (void)reloadLog { self.logV.text=self.logS.selectedSegmentIndex?latestCrash():(sysGetS("kern.tulip.klog")?:@"SWEETLOG yok"); if(self.logS.selectedSegmentIndex==2)self.logV.text=cellLogText();}
- (UIButton*)cB:(NSString*)t t:(int)g{
 UIColor *c=g==1?RGB(48,209,88):g==2?RGB(10,132,255):g==0?RGB(255,69,58):g==10?RGB(191,90,242):g==99?RGB(255,159,10):RGB(100,210,255);
 UIButton *b=[self pB:t t:g c:c];[b removeTarget:self action:@selector(onPwr:) forControlEvents:64];
 [b addTarget:self action:@selector(onCell:) forControlEvents:64];return b;}
- (void)onCell:(UIButton*)b{int a=(int)b.tag;
 if(a==98){self.logS.selectedSegmentIndex=2;[self reloadLog];return;}
 if(a==99){cellSetApnUI(self,^{[self tick];if(self.logS.selectedSegmentIndex==2)[self reloadLog];});return;}
 BOOL ok=sysSetI("kern.tulip.cell_ctl",a);
 self.cellL.text=ok?[NSString stringWithFormat:@"%@ OK (ctl=%d)",b.currentTitle,a]:@"cell_ctl yok";
 dispatch_after(dispatch_time(0,300000000LL),dispatch_get_main_queue(),^{[self tick];if(self.logS.selectedSegmentIndex==2)[self reloadLog];});}
- (void)copyLog { UIPasteboard.generalPasteboard.string=self.logV.text?:@""; }
- (void)tick {
    BattInfo b=readBatt(); int die=0; BOOL hd=sysGetI("kern.tulip.cpu_temp_c",&die);
    if (b.ok) {
        [self.gr pushMA:b.ma temp:b.c chg:b.chg];
        self.pwrL.text=[NSString stringWithFormat:@"%@ %+d mA  (%+.2f W)",b.chg?@"SARJ":@"TUKETIM",b.ma,b.w];
        self.pwrL.textColor=b.chg?RGB(255,179,64):(b.ma<-600?RGB(255,69,58):RGB(48,209,88));
        { char is[160]=""; size_t il=159; if(!sysctlbyname("kern.tulip.idle_state",is,&il,NULL,0)) self.idleL.text=@(is); }
        { char ps[128]=""; size_t pl=127; if(!sysctlbyname("kern.tulip.p2_state",ps,&pl,NULL,0)) self.p2L.text=@(ps); }
        NSString *ds=hd?[NSString stringWithFormat:@"%.1f C",die/10.0]:@"--";
        self.gpsL.text=gpsStateText();
        self.subL.text=[NSString stringWithFormat:@"%.2f V  |  Pil %%%d (%.1f C)  |  Die: %@  |  %d/%d mAh",b.mv/1000.0,b.pct,b.c,ds,b.cap,b.des];
    }
    int tot=0,gl=0,sl=0,gm=0,sm=0,gpm=0,gpb=0; readCpuLoad(&tot,&gl,&sl);
    BOOL g0=sysGetI("kern.tulip.gold_mhz",&gm), s0=sysGetI("kern.tulip.silver_mhz",&sm);
    BOOL gp0=sysGetI("kern.tulip.gpu_mhz",&gpm), gb0=sysGetI("kern.tulip.gpu_busy",&gpb);
    self.cpuL.text=[NSString stringWithFormat:@"CPU %d%% | Gold %d%% (%@) | Silv %d%% (%@)",
        tot,gl,g0?[NSString stringWithFormat:@"%dM",gm]:@"--",sl,s0?[NSString stringWithFormat:@"%dM",sm]:@"--"];
    self.gpuL.text=[NSString stringWithFormat:@"GPU %@ (%@) | RAM %d MB | sapd:%@",
        gb0?[NSString stringWithFormat:@"%d%%",gpb]:@"--%",gp0?[NSString stringWithFormat:@"%dM",gpm]:@"--",freeRamMB(),probeSapd()?@"OK":@"OFF"];
    self.gBar.progress=gl/100.0f; self.sBar.progress=sl/100.0f; self.gpuBar.progress=gb0?gpb/100.0f:0;
    { char cs[160]=""; size_t cl=159; if(!sysctlbyname("kern.tulip.chg_state",cs,&cl,NULL,0)) self.chgL.text=@(cs); }
    for(int i=0;i<8;i++){int pc=gCorePct[i],on=gCoreOn[i],mz=i<4?gm:sm; UILabel *l=self.cLbls[i]; UIProgressView *b=self.cBars[i];
        l.text=[NSString stringWithFormat:@"%c%d %4dM %2d%% %s",i<4?'G':'S',i%4,on?mz:0,pc,!on?"OFF":(pc?"ON":"IDL")];
        l.textColor=!on?RGB(100,100,110):(pc>=80?RGB(255,69,58):(pc?UIColor.whiteColor:RGB(145,155,170))); b.progress=on?pc/100.0f:0;}
    if(!self.benchSw.on){int dh=60;sysGetI("kern.tulip.disp_hz",&dh);self.fpsL.text=[NSString stringWithFormat:@"HW: %d Hz | Bench kapali",dh];} self.topL.text=readTopProcs(); int cu=0,cd=0,cb=0;
    if (sysGetI("kern.tulip.cellular_up",&cu)&&cu) {
        sysGetI("kern.tulip.cellular_dbm",&cd); sysGetI("kern.tulip.cellular_bars",&cb);
        self.sysL.text=[NSString stringWithFormat:@"4G:%@ (%db %ddBm) %@",
            sysGetS("kern.tulip.cellular_operator")?:@"--",cb,cd,sysGetS("kern.tulip.cellular_ip")?:@"--"];
    } else { NSString *oc=sysGetS("kern.tulip.oc_state"); self.sysL.text=oc?[NSString stringWithFormat:@"OC: %@",oc]:@"Modem: 4G pasif | Wi-Fi aktif"; }
}
@end
@interface AppD:UIResponder<UIApplicationDelegate>
@property (nonatomic,strong) UIWindow *window;
@end
@implementation AppD
-(BOOL)application:(UIApplication*)a didFinishLaunchingWithOptions:(NSDictionary*)o{
    self.window=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];
    self.window.overrideUserInterfaceStyle=2; self.window.rootViewController=[VC new];
    [self.window makeKeyAndVisible]; return YES;
}
@end
int main(int c,char**v){@autoreleasepool{return UIApplicationMain(c,v,nil,@"AppD");}}
