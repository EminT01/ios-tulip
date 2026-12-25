#import <UIKit/UIKit.h>
#import <sys/sysctl.h>
#define RGB(r,g,b) [UIColor colorWithRed:(r)/255.0 green:(g)/255.0 blue:(b)/255.0 alpha:1]
static BOOL sGet(const char *k,int *o){size_t l=sizeof(*o);return sysctlbyname(k,o,&l,NULL,0)==0;}
static BOOL sSet(const char *k,int v){return sysctlbyname(k,NULL,NULL,&v,sizeof(v))==0;}
static const uint32_t kIR[4][12]={
 {0x20DF10EF,0x20DF906F,0x20DFD02F,0x20DF40BF,0x20DFC03F,0x20DF00FF,0x20DF807F,0x20DF02FD,0x20DF827D,0x20DFE01F,0x20DF609F,0x20DF22DD},
 {0xE0E040BF,0xE0E0F00F,0xE0E0807F,0xE0E0E01F,0xE0E0D02F,0xE0E048B7,0xE0E008F7,0xE0E006F9,0xE0E08679,0xE0E0A659,0xE0E046B9,0xE0E016E9},
 {0x04FB40BF,0x04FBC03F,0x04FB30CF,0x04FB50AF,0x04FBD02F,0x04FB10EF,0x04FB906F,0x04FB08F7,0x04FB8877,0x04FB48B7,0x04FBC837,0x04FB28D7},
 {0x00FF02FD,0x00FF22DD,0x00FF629D,0x00FFA857,0x00FFE01F,0x00FF906F,0x00FF6897,0x00FF18E7,0x00FF4AB5,0x00FF10EF,0x00FF5AA5,0x00FF38C7}
};
@interface VC : UIViewController
@property UISegmentedControl *brS;
@property UILabel *stL,*pinL,*ledL,*fpL;
@property UISlider *ledSl;
@end
@implementation VC
- (UIButton*)btn:(NSString*)t bg:(UIColor*)c tag:(NSInteger)tg act:(SEL)a {
    UIButton *b=[UIButton buttonWithType:1]; [b setTitle:t forState:0]; b.tag=tg;
    b.backgroundColor=c; [b setTitleColor:UIColor.whiteColor forState:0];
    b.titleLabel.font=[UIFont boldSystemFontOfSize:13]; b.layer.cornerRadius=11;
    [b.heightAnchor constraintEqualToConstant:44].active=YES; [b addTarget:self action:a forControlEvents:64]; return b;
}
- (UIStackView*)row:(NSArray*)v { UIStackView *r=[[UIStackView alloc] initWithArrangedSubviews:v]; r.distribution=1; r.spacing=8; return r; }
- (void)viewDidLoad {
    [super viewDidLoad]; self.view.backgroundColor=RGB(10,10,14);
    UIStackView *st=[UIStackView new]; st.axis=1; st.spacing=10; st.translatesAutoresizingMaskIntoConstraints=NO; [self.view addSubview:st];
    UILayoutGuide *g=self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[[st.topAnchor constraintEqualToAnchor:g.topAnchor constant:8],[st.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:14],[st.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-14]]];
    self.stL=[UILabel new]; self.stL.text=@"TulipIR  •  LED & FP Panel"; self.stL.textColor=RGB(100,210,255);
    self.stL.font=[UIFont monospacedSystemFontOfSize:16 weight:UIFontWeightBold]; [st addArrangedSubview:self.stL];
    self.brS=[[UISegmentedControl alloc] initWithItems:@[@"LG",@"Samsung",@"Vestel",@"Mi/Genel"]]; self.brS.selectedSegmentIndex=0; [st addArrangedSubview:self.brS];
    UIColor *d=RGB(28,30,38),*rd=RGB(220,45,45),*bl=RGB(10,132,255);
    NSArray *nm=@[@"POWER",@"MUTE",@"KAYNAK",@"VOL +",@"VOL -",@"CH +",@"CH -",@"▲",@"▼",@"◀",@"▶",@"OK"];
    for (int i=0;i<12;i+=3) [st addArrangedSubview:[self row:@[[self btn:nm[i] bg:i==0?rd:d tag:i act:@selector(tx:)],[self btn:nm[i+1] bg:d tag:i+1 act:@selector(tx:)],[self btn:nm[i+2] bg:i==9?bl:d tag:i+2 act:@selector(tx:)]]]];
    self.pinL=[UILabel new]; self.pinL.textColor=RGB(255,214,10); self.pinL.font=[UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightSemibold];
    [st addArrangedSubview:[self row:@[[self btn:@"GPIO -" bg:d tag:-1 act:@selector(pin:)],[self btn:@"GPIO +" bg:d tag:1 act:@selector(pin:)],[self btn:@"Tile" bg:d tag:1000 act:@selector(pin:)]]]];
    [st addArrangedSubview:self.pinL];
    self.ledL=[UILabel new]; self.ledL.text=@"On Beyaz LED: 0"; self.ledL.textColor=UIColor.whiteColor; self.ledL.font=[UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightBold];
    self.ledSl=[UISlider new]; self.ledSl.maximumValue=255; [self.ledSl addTarget:self action:@selector(led) forControlEvents:4096];
    self.fpL=[UILabel new]; self.fpL.textColor=RGB(48,209,88); self.fpL.font=[UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightBold];
    for (id v in @[self.ledL,self.ledSl,[self row:@[[self btn:@"LED Kapat" bg:d tag:0 act:@selector(ledB:)],[self btn:@"LED Tam" bg:bl tag:255 act:@selector(ledB:)]]],self.fpL]) [st addArrangedSubview:v];
    [self updPin]; [NSTimer scheduledTimerWithTimeInterval:0.25 target:self selector:@selector(tick) userInfo:nil repeats:YES];
}
- (void)updPin { int p=53; sGet("kern.tulip.ir_gpio",&p); self.pinL.text=[NSString stringWithFormat:@"IR Pin: %s GPIO %d (val=%d)",p>=2000?"SOUTH":(p>=1000?"CENTER":"NORTH"),p%1000,p]; }
- (void)pin:(UIButton*)b { int p=53; sGet("kern.tulip.ir_gpio",&p); p=(p+(int)b.tag+3000)%3000; sSet("kern.tulip.ir_gpio",p); [self updPin]; }
- (void)tx:(UIButton*)b { uint32_t c=kIR[self.brS.selectedSegmentIndex][b.tag]; sSet("kern.tulip.ir_tx",(int)c); self.stL.text=[NSString stringWithFormat:@"IR Gonderildi: 0x%08X",c]; }
- (void)led { int v=(int)self.ledSl.value; sSet("kern.tulip.led",v); self.ledL.text=[NSString stringWithFormat:@"On Beyaz LED: %d / 255",v]; }
- (void)ledB:(UIButton*)b { self.ledSl.value=(float)b.tag; [self led]; }
- (void)tick { int f=-1; sGet("kern.tulip.fp_irq",&f); self.fpL.text=[NSString stringWithFormat:@"Parmak Izi GPIO 72: %s (%d)",f==1?"DOKUNULDU":(f==0?"BOS":"2025 kernel bekleniyor"),f]; }
@end
@interface AppD:UIResponder<UIApplicationDelegate>
@property (nonatomic,strong) UIWindow *window;
@end
@implementation AppD
-(BOOL)application:(UIApplication*)a didFinishLaunchingWithOptions:(NSDictionary*)o{
 self.window=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds]; self.window.overrideUserInterfaceStyle=2;
 self.window.rootViewController=[VC new]; [self.window makeKeyAndVisible]; return YES;
}
@end
int main(int c,char**v){@autoreleasepool{return UIApplicationMain(c,v,nil,@"AppD");}}
