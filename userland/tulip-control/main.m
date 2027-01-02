#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <CoreBluetooth/CoreBluetooth.h>
#include <arpa/inet.h>
#include <ifaddrs.h>
#include <sys/sysctl.h>

static NSString *sysStr(const char *k) {
  static char b[4096]; size_t sz = sizeof(b)-1;
  if (sysctlbyname(k, b, &sz, NULL, 0) != 0) return @"";
  b[sz < sizeof(b) ? sz : sizeof(b)-1] = 0;
  return [NSString stringWithUTF8String:b] ?: @"";
}
static int sysGetI(const char *k, int def) {
  int v = def; size_t sz = sizeof(v);
  return sysctlbyname(k, &v, &sz, NULL, 0) == 0 ? v : def;
}
static void sysSetI(const char *k, int v) {
  sysctlbyname(k, NULL, NULL, &v, sizeof(v));
}
static NSString *kv(NSString *s, NSString *k) {
  NSRange r = [s rangeOfString:k]; if (r.location == NSNotFound) return @"";
  NSString *t = [s substringFromIndex:NSMaxRange(r)];
  NSRange sp = [t rangeOfCharacterFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  return sp.location == NSNotFound ? t : [t substringToIndex:sp.location];
}
static BOOL wifiUp(void) {
  struct ifaddrs *ia = NULL, *p; BOOL ok = NO;
  if (getifaddrs(&ia) != 0) return NO;
  for (p = ia; p; p = p->ifa_next) {
    if (!p->ifa_name || strcmp(p->ifa_name, "en0") != 0) continue;
    if (!p->ifa_addr || p->ifa_addr->sa_family != AF_INET) continue;
    uint32_t a = ntohl(((struct sockaddr_in *)p->ifa_addr)->sin_addr.s_addr);
    if (a && (a >> 16) != 0xa9fe) { ok = YES; break; }
  }
  freeifaddrs(ia); return ok;
}
@interface SigView : UIView
@property (nonatomic) int bars;
@end
@implementation SigView
- (void)setBars:(int)b { _bars = b; [self setNeedsDisplay]; }
- (void)drawRect:(CGRect)r {
  CGContextRef c = UIGraphicsGetCurrentContext();
  CGFloat w = 4.5, g = 3.0, h = r.size.height;
  for (int i = 0; i < 5; i++) {
    CGFloat bh = h * (0.28 + 0.18 * i);
    UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(i*(w+g), h-bh, w, bh) cornerRadius:2];
    [(i < _bars ? UIColor.whiteColor : [UIColor colorWithWhite:1 alpha:0.25]) setFill];
    [p fill];
  }
  (void)c;
}
@end

@interface TileBtn : UIControl
@property (nonatomic, strong) UIImageView *ic;
@property (nonatomic, strong) UILabel *ti, *su;
@property (nonatomic, strong) UIColor *onCol;
- (instancetype)initWithSym:(NSString *)sym title:(NSString *)t color:(UIColor *)c;
- (void)setOn:(BOOL)on sub:(NSString *)s;
@end
@implementation TileBtn
- (instancetype)initWithSym:(NSString *)sym title:(NSString *)t color:(UIColor *)c {
  if ((self = [super init])) {
    self.onCol = c; self.layer.cornerRadius = 26;
    self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.13];
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:34 weight:UIImageSymbolWeightSemibold];
    self.ic = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:sym withConfiguration:cfg]];
    self.ic.tintColor = UIColor.whiteColor; self.ic.contentMode = UIViewContentModeScaleAspectFit;
    self.ti = [UILabel new]; self.ti.text = t; self.ti.textColor = UIColor.whiteColor;
    self.ti.font = [UIFont systemFontOfSize:19 weight:UIFontWeightBold];
    self.su = [UILabel new]; self.su.textColor = [UIColor colorWithWhite:1 alpha:0.82];
    self.su.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    UIStackView *st = [[UIStackView alloc] initWithArrangedSubviews:@[self.ic, self.ti, self.su]];
    st.axis = UILayoutConstraintAxisVertical; st.alignment = UIStackViewAlignmentLeading; st.spacing = 6;
    st.userInteractionEnabled = NO; st.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:st];
    [NSLayoutConstraint activateConstraints:@[
      [st.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:20],
      [st.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-16],
      [st.centerYAnchor constraintEqualToAnchor:self.centerYAnchor]]];
  }
  return self;
}
- (void)setOn:(BOOL)on sub:(NSString *)s {
  self.su.text = s;
  self.backgroundColor = on ? self.onCol : [UIColor colorWithWhite:1 alpha:0.13];
}
- (void)setHighlighted:(BOOL)h { [super setHighlighted:h]; self.alpha = h ? 0.72 : 1.0; }
@end
@interface CCVC : UIViewController <CBCentralManagerDelegate>
@property (nonatomic, strong) TileBtn *b4g, *bgps, *bwifi, *bbt, *bfl, *bset;
@property (nonatomic, strong) SigView *sig;
@property (nonatomic, strong) UILabel *topL, *batL;
@property (nonatomic, strong) UISlider *br;
@property (nonatomic, strong) CBCentralManager *cb;
@property (nonatomic) BOOL torchOn, cellOn;
@end
@implementation CCVC
- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.10 alpha:1];
  UIDevice.currentDevice.batteryMonitoringEnabled = YES;
  self.cb = [[CBCentralManager alloc] initWithDelegate:self queue:nil options:@{CBCentralManagerOptionShowPowerAlertKey:@NO}];
  self.sig = [[SigView alloc] initWithFrame:CGRectMake(0,0,36,18)]; self.sig.backgroundColor = UIColor.clearColor;
  [self.sig.widthAnchor constraintEqualToConstant:36].active = YES;
  [self.sig.heightAnchor constraintEqualToConstant:18].active = YES;
  self.topL = [UILabel new]; self.topL.textColor = UIColor.whiteColor;
  self.topL.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
  self.batL = [UILabel new]; self.batL.textColor = [UIColor colorWithWhite:1 alpha:0.85];
  self.batL.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
  UIStackView *top = [[UIStackView alloc] initWithArrangedSubviews:@[self.sig, self.topL, [UIView new], self.batL]];
  top.alignment = UIStackViewAlignmentCenter; top.spacing = 10;
  self.b4g = [[TileBtn alloc] initWithSym:@"antenna.radiowaves.left.and.right" title:@"4G Veri" color:UIColor.systemGreenColor];
  self.bgps = [[TileBtn alloc] initWithSym:@"location.fill" title:@"GPS" color:UIColor.systemBlueColor];
  self.bwifi = [[TileBtn alloc] initWithSym:@"wifi" title:@"Wi-Fi" color:UIColor.systemBlueColor];
  self.bbt = [[TileBtn alloc] initWithSym:@"wave.3.right" title:@"Bluetooth" color:UIColor.systemIndigoColor];
  self.bfl = [[TileBtn alloc] initWithSym:@"flashlight.off.fill" title:@"Fener" color:UIColor.systemOrangeColor];
  self.bset = [[TileBtn alloc] initWithSym:@"gearshape.fill" title:@"Ayarlar" color:UIColor.systemGrayColor];
  [self.b4g addTarget:self action:@selector(tap4g) forControlEvents:UIControlEventTouchUpInside];
  [self.bgps addTarget:self action:@selector(tapGps) forControlEvents:UIControlEventTouchUpInside];
  [self.bwifi addTarget:self action:@selector(tapWifi) forControlEvents:UIControlEventTouchUpInside];
  [self.bbt addTarget:self action:@selector(tapBt) forControlEvents:UIControlEventTouchUpInside];
  [self.bfl addTarget:self action:@selector(tapFl) forControlEvents:UIControlEventTouchUpInside];
  [self.bset addTarget:self action:@selector(tapSet) forControlEvents:UIControlEventTouchUpInside];
  UIView *brBox = [UIView new]; brBox.layer.cornerRadius = 22; brBox.backgroundColor = [UIColor colorWithWhite:1 alpha:0.13];
  UIImageView *sun = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"sun.max.fill"]];
  sun.tintColor = UIColor.whiteColor;
  self.br = [UISlider new]; self.br.minimumValue = 0.05; self.br.maximumValue = 1.0;
  self.br.value = UIScreen.mainScreen.brightness; self.br.minimumTrackTintColor = UIColor.whiteColor;
  [self.br addTarget:self action:@selector(chgBr) forControlEvents:UIControlEventValueChanged];
  UIStackView *brRow = [[UIStackView alloc] initWithArrangedSubviews:@[sun, self.br]];
  brRow.spacing = 12; brRow.alignment = UIStackViewAlignmentCenter; brRow.translatesAutoresizingMaskIntoConstraints = NO;
  [brBox addSubview:brRow];
  [NSLayoutConstraint activateConstraints:@[
    [brBox.heightAnchor constraintEqualToConstant:64],
    [brRow.leadingAnchor constraintEqualToAnchor:brBox.leadingAnchor constant:18],
    [brRow.trailingAnchor constraintEqualToAnchor:brBox.trailingAnchor constant:-18],
    [brRow.centerYAnchor constraintEqualToAnchor:brBox.centerYAnchor]]];
  UIStackView *r1 = [[UIStackView alloc] initWithArrangedSubviews:@[self.b4g, self.bgps]];
  UIStackView *r2 = [[UIStackView alloc] initWithArrangedSubviews:@[self.bwifi, self.bbt]];
  UIStackView *r3 = [[UIStackView alloc] initWithArrangedSubviews:@[self.bfl, self.bset]];
  for (UIStackView *r in @[r1, r2, r3]) { r.distribution = UIStackViewDistributionFillEqually; r.spacing = 14; [r.heightAnchor constraintEqualToConstant:126].active = YES; }
  UIStackView *col = [[UIStackView alloc] initWithArrangedSubviews:@[top, r1, r2, brBox, r3]];
  col.axis = UILayoutConstraintAxisVertical; col.spacing = 16; col.translatesAutoresizingMaskIntoConstraints = NO;
  [self.view addSubview:col];
  UILayoutGuide *g = self.view.safeAreaLayoutGuide;
  [NSLayoutConstraint activateConstraints:@[
    [col.topAnchor constraintEqualToAnchor:g.topAnchor constant:20],
    [col.leadingAnchor constraintEqualToAnchor:g.leadingAnchor constant:18],
    [col.trailingAnchor constraintEqualToAnchor:g.trailingAnchor constant:-18]]];
  [self tick];
  [NSTimer scheduledTimerWithTimeInterval:1.5 target:self selector:@selector(tick) userInfo:nil repeats:YES];
}
- (void)centralManagerDidUpdateState:(CBCentralManager *)c { (void)c; [self tick]; }
- (void)tick {
  NSString *cs = sysStr("kern.tulip.cell_state");
  int bars = kv(cs, @"bars=").intValue, data = kv(cs, @"data=").intValue;
  NSString *op = kv(cs, @"op="), *rat = kv(cs, @"rat=");
  self.cellOn = (data == 1); self.sig.bars = bars;
  self.topL.text = op.length ? [NSString stringWithFormat:@"%@  %@", op, rat] : @"Hücresel";
  int pct = (int)(UIDevice.currentDevice.batteryLevel * 100);
  self.batL.text = pct >= 0 ? [NSString stringWithFormat:@"%%%d", pct] : @"";
  [self.b4g setOn:self.cellOn sub:self.cellOn ? [NSString stringWithFormat:@"%@ • %d diş", rat.length?rat:@"4G", bars] : [NSString stringWithFormat:@"Kapalı • %d diş", bars]];
  int gOn = sysGetI("kern.tulip.gps_ctl", 0);
  NSString *gf = gOn ? sysStr("kern.tulip.gps_fix") : @"";
  NSString *sv = kv(gf, @"sv=");
  [self.bgps setOn:gOn!=0 sub:gOn ? (sv.length ? [NSString stringWithFormat:@"%@ uydu", sv] : @"Açık") : @"Kapalı"];
  BOOL wf = wifiUp(); [self.bwifi setOn:wf sub:wf ? @"Bağlı" : @"Kapalı"];
  BOOL bt = (self.cb.state == CBManagerStatePoweredOn); [self.bbt setOn:bt sub:bt ? @"Açık" : @"Kapalı"];
  [self.bfl setOn:self.torchOn sub:self.torchOn ? @"Açık" : @"Kapalı"];
  [self.bset setOn:NO sub:@"iOS"];
}
- (void)tap4g { sysSetI("kern.tulip.cell_ctl", self.cellOn ? 0 : 2); [self tick]; }
- (void)tapGps { sysSetI("kern.tulip.gps_ctl", sysGetI("kern.tulip.gps_ctl", 0) ? 0 : 1); [self tick]; }
- (void)openU:(NSString *)u { [UIApplication.sharedApplication openURL:[NSURL URLWithString:u] options:@{} completionHandler:nil]; }
- (void)tapWifi { [self openU:@"App-prefs:WIFI"]; }
- (void)tapBt { [self openU:@"App-prefs:Bluetooth"]; }
- (void)tapSet { [self openU:@"App-prefs:"]; }
- (void)chgBr { UIScreen.mainScreen.brightness = self.br.value; }
- (void)tapFl {
  self.torchOn = !self.torchOn;
  AVCaptureDevice *d = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
  if (d.hasTorch && [d lockForConfiguration:nil]) {
    d.torchMode = self.torchOn ? AVCaptureTorchModeOn : AVCaptureTorchModeOff; [d unlockForConfiguration];
  } else { sysSetI("kern.tulip.led", self.torchOn ? 255 : 0); }
  [self tick];
}
@end
@interface AppD : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation AppD
- (BOOL)application:(UIApplication *)a didFinishLaunchingWithOptions:(NSDictionary *)o {
  (void)a; (void)o; self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  self.window.rootViewController = [CCVC new]; [self.window makeKeyAndVisible]; return YES;
}
@end
int main(int argc, char *argv[]) { @autoreleasepool { return UIApplicationMain(argc, argv, nil, @"AppD"); } }
