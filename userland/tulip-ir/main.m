#import <UIKit/UIKit.h>
#include <sys/sysctl.h>
#include <string.h>
static int sget(const char *k){int v=-1;size_t l=sizeof(v);return sysctlbyname(k,&v,&l,NULL,0)==0?v:-1;}
static void sset(const char *k,int v){sysctlbyname(k,NULL,NULL,&v,sizeof(v));}
static void sstr(const char *k,const char *s){sysctlbyname(k,NULL,NULL,(void*)s,strlen(s));}
static const uint32_t kTV[4][8]={
 {0x20DF10EF,0x20DF906F,0x20DF40BF,0x20DFC03F,0x20DF00FF,0x20DF807F,0x20DFD02F,0x20DF22DD},
 {0xE0E040BF,0xE0E0F00F,0xE0E0E01F,0xE0E0D02F,0xE0E048B7,0xE0E008F7,0xE0E0807F,0xE0E016E9},
 {0x00FF10EF,0x00FF08F7,0x00FF20DF,0x00FFA05F,0x00FF609F,0x00FFE01F,0x00FF50AF,0x00FF906F},
 {0x00FF00FF,0x00FF807F,0x00FF40BF,0x00FFC03F,0x00FF20DF,0x00FFA05F,0x00FF609F,0x00FFE01F}};
static void sendMHI(int is88,int pwr,int mode,int temp){
 uint8_t b[19]; memset(b,0,sizeof(b)); int n=is88?11:19;
 b[0]=0xAD; b[1]=0x51; b[2]=0x3C;
 if(is88){b[3]=0xD9;b[4]=0x26;b[9]=(uint8_t)((mode&7)|((pwr&1)<<3)|(((31-temp)&15)<<4));}
 else{b[3]=0xE5;b[4]=0x1A;b[5]=(uint8_t)((mode&7)|((pwr&1)<<3));b[7]=(uint8_t)((temp-17)&15);}
 for(int i=5;i<n-1;i+=2) b[i+1]=(uint8_t)~b[i];
 char hx[44]; for(int i=0;i<n;i++) sprintf(hx+i*2,"%02X",b[i]);
 sset("kern.tulip.ir_gpio",24); sstr("kern.tulip.ir_mhi",hx);
}
@interface IRVC:UIViewController
@property(nonatomic,strong)UILabel *st,*tpL,*ledL,*fpL;
@property(nonatomic,strong)UISegmentedControl *mhiS,*tvS;
@property(nonatomic,strong)UISlider *ledS;
@property(nonatomic)int temp;
@end
@implementation IRVC
-(UIButton*)mkB:(NSString*)t f:(CGRect)f c:(UIColor*)c tg:(NSInteger)tg a:(SEL)a{
 UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem]; b.frame=f; b.tag=tg;
 [b setTitle:t forState:0]; [b setTitleColor:UIColor.whiteColor forState:0];
 b.titleLabel.font=[UIFont boldSystemFontOfSize:13]; b.backgroundColor=c; b.layer.cornerRadius=10;
 [b addTarget:self action:a forControlEvents:UIControlEventTouchUpInside]; return b;
}
-(void)viewDidLoad{
 [super viewDidLoad]; self.temp=24; self.view.backgroundColor=[UIColor colorWithWhite:0.06 alpha:1];
 CGFloat W=self.view.bounds.size.width, y=48;
 UIScrollView *sv=[[UIScrollView alloc]initWithFrame:self.view.bounds]; [self.view addSubview:sv];
 UILabel *h=[[UILabel alloc]initWithFrame:CGRectMake(16,y,W-32,26)];
 h.text=@"TulipIR v2 (GPIO 24)"; h.textColor=UIColor.whiteColor; h.font=[UIFont boldSystemFontOfSize:20];
 [sv addSubview:h]; y+=28;
 self.st=[[UILabel alloc]initWithFrame:CGRectMake(16,y,W-32,18)];
 self.st.text=@"MHI Klima + TV + Oto LED"; self.st.textColor=[UIColor colorWithRed:0.3 green:0.95 blue:0.5 alpha:1];
 self.st.font=[UIFont systemFontOfSize:12]; [sv addSubview:self.st]; y+=26;
 self.mhiS=[[UISegmentedControl alloc]initWithItems:@[@"MHI-152 (ZMS)",@"MHI-88 (ZJS)"]];
 self.mhiS.frame=CGRectMake(16,y,W-32,32); self.mhiS.selectedSegmentIndex=0; [sv addSubview:self.mhiS]; y+=40;
 [sv addSubview:[self mkB:@"-" f:CGRectMake(16,y,70,40) c:[UIColor colorWithWhite:0.2 alpha:1] tg:-1 a:@selector(mhiT:)]];
 self.tpL=[[UILabel alloc]initWithFrame:CGRectMake(94,y,W-188,40)]; self.tpL.text=@"24 C";
 self.tpL.textColor=UIColor.whiteColor; self.tpL.textAlignment=NSTextAlignmentCenter;
 self.tpL.font=[UIFont boldSystemFontOfSize:22]; [sv addSubview:self.tpL];
 [sv addSubview:[self mkB:@"+" f:CGRectMake(W-86,y,70,40) c:[UIColor colorWithWhite:0.2 alpha:1] tg:1 a:@selector(mhiT:)]]; y+=48;
 CGFloat bw=(W-44)/4;
 [sv addSubview:[self mkB:@"Sogut" f:CGRectMake(16,y,bw,42) c:[UIColor colorWithRed:0.1 green:0.45 blue:0.85 alpha:1] tg:1 a:@selector(mhiB:)]];
 [sv addSubview:[self mkB:@"Isit" f:CGRectMake(20+bw,y,bw,42) c:[UIColor colorWithRed:0.85 green:0.4 blue:0.1 alpha:1] tg:4 a:@selector(mhiB:)]];
 [sv addSubview:[self mkB:@"Oto" f:CGRectMake(24+bw*2,y,bw,42) c:[UIColor colorWithRed:0.15 green:0.6 blue:0.55 alpha:1] tg:0 a:@selector(mhiB:)]];
 [sv addSubview:[self mkB:@"Kapa" f:CGRectMake(28+bw*3,y,bw,42) c:[UIColor colorWithRed:0.75 green:0.15 blue:0.15 alpha:1] tg:9 a:@selector(mhiB:)]]; y+=56;
 self.tvS=[[UISegmentedControl alloc]initWithItems:@[@"LG",@"Samsung",@"Vestel",@"Mi"]];
 self.tvS.frame=CGRectMake(16,y,W-32,32); self.tvS.selectedSegmentIndex=0; [sv addSubview:self.tvS]; y+=40;
 NSArray *tn=@[@"GUC",@"SESSIZ",@"SES+",@"SES-",@"KNL+",@"KNL-",@"KAYNAK",@"OK"];
 for(int i=0;i<8;i++) [sv addSubview:[self mkB:tn[i] f:CGRectMake(16+(i%4)*(bw+4),y+(i/4)*46,bw,40) c:(i==0?[UIColor colorWithRed:0.7 green:0.15 blue:0.15 alpha:1]:[UIColor colorWithWhite:0.18 alpha:1]) tg:i a:@selector(tvB:)]];
 y+=104;
 self.ledL=[[UILabel alloc]initWithFrame:CGRectMake(16,y,W-32,20)]; self.ledL.text=@"On Beyaz LED (Oto Sarj)";
 self.ledL.textColor=UIColor.whiteColor; self.ledL.font=[UIFont boldSystemFontOfSize:14]; [sv addSubview:self.ledL]; y+=24;
 self.ledS=[[UISlider alloc]initWithFrame:CGRectMake(16,y,W-32,32)]; self.ledS.maximumValue=255;
 [self.ledS addTarget:self action:@selector(ledC:) forControlEvents:UIControlEventValueChanged]; [sv addSubview:self.ledS]; y+=38;
 CGFloat lw=(W-40)/3;
 [sv addSubview:[self mkB:@"Oto (Sarj)" f:CGRectMake(16,y,lw,36) c:[UIColor colorWithRed:0.15 green:0.55 blue:0.3 alpha:1] tg:-1 a:@selector(ledB:)]];
 [sv addSubview:[self mkB:@"Kapa" f:CGRectMake(20+lw,y,lw,36) c:[UIColor colorWithWhite:0.2 alpha:1] tg:0 a:@selector(ledB:)]];
 [sv addSubview:[self mkB:@"%100" f:CGRectMake(24+lw*2,y,lw,36) c:[UIColor colorWithRed:0.35 green:0.45 blue:0.75 alpha:1] tg:255 a:@selector(ledB:)]]; y+=50;
 self.fpL=[[UILabel alloc]initWithFrame:CGRectMake(16,y,W-140,36)]; self.fpL.text=@"Parmak Izi: --";
 self.fpL.textColor=UIColor.whiteColor; self.fpL.font=[UIFont systemFontOfSize:13]; [sv addSubview:self.fpL];
 [sv addSubview:[self mkB:@"Uyandir" f:CGRectMake(W-116,y,100,36) c:[UIColor colorWithRed:0.45 green:0.25 blue:0.75 alpha:1] tg:2 a:@selector(fpR:)]]; y+=56;
 sv.contentSize=CGSizeMake(W,y);
 [NSTimer scheduledTimerWithTimeInterval:0.35 target:self selector:@selector(tick) userInfo:nil repeats:YES];
}
-(void)mhiT:(UIButton*)b{self.temp=MAX(17,MIN(31,self.temp+(int)b.tag));self.tpL.text=[NSString stringWithFormat:@"%d C",self.temp];}
-(void)mhiB:(UIButton*)b{int p=(b.tag!=9),m=(p?(int)b.tag:1),s=(int)self.mhiS.selectedSegmentIndex;sendMHI(s,p,m,self.temp);self.st.text=[NSString stringWithFormat:@"MHI-%d %@ %dC",s?88:152,p?@"ACIK":@"KAPALI",self.temp];}
-(void)tvB:(UIButton*)b{sset("kern.tulip.ir_gpio",24);sset("kern.tulip.ir_tx",(int)kTV[self.tvS.selectedSegmentIndex][b.tag]);self.st.text=@"TV NEC gonderildi (GPIO 24)";}
-(void)ledC:(UISlider*)s{int v=(int)s.value;sset("kern.tulip.led",v);self.ledL.text=[NSString stringWithFormat:@"On Beyaz LED: %d/255",v];}
-(void)ledB:(UIButton*)b{int v=(int)b.tag;sset("kern.tulip.led",v);if(v>=0)self.ledS.value=v;self.ledL.text=v<0?@"On Beyaz LED: Oto (Sarj)":[NSString stringWithFormat:@"On Beyaz LED: %d/255",v];}
-(void)fpR:(UIButton*)b{sset("kern.tulip.fp_mode",2);self.st.text=@"FP GPIO 20 reset atildi";}
-(void)tick{int v=sget("kern.tulip.fp_irq");self.fpL.text=[NSString stringWithFormat:@"Parmak Izi IRQ72: %d",v];}
@end
@interface AD:UIResponder<UIApplicationDelegate>
@property(nonatomic,strong)UIWindow *window;
@end
@implementation AD
-(BOOL)application:(UIApplication*)a didFinishLaunchingWithOptions:(NSDictionary*)o{
 self.window=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];
 self.window.rootViewController=[IRVC new]; [self.window makeKeyAndVisible]; return YES;
}
@end
int main(int c,char **v){@autoreleasepool{return UIApplicationMain(c,v,nil,NSStringFromClass([AD class]));}}
