static NSMutableArray *gChat;
static NSString *sysStr(const char *k) {
  size_t l=0; if(sysctlbyname(k,NULL,&l,NULL,0)||!l) return @"";
  char *b=calloc(1,l+1); if(!b) return @""; sysctlbyname(k,b,&l,NULL,0);
  NSString *s=[NSString stringWithUTF8String:b]?:@""; free(b); return s;
}
static void addChat(NSString *w, NSString *m) {
  if(!m.length) return; if(!gChat) gChat=[NSMutableArray array];
  NSDateFormatter *df=[NSDateFormatter new]; df.dateFormat=@"HH:mm:ss";
  @synchronized(gChat){[gChat addObject:@{@"s":w,@"t":[df stringFromDate:NSDate.date],@"m":m}]; if(gChat.count>60)[gChat removeObjectAtIndex:0];}
}
static BOOL handleChatAPI(int fd, const char *m, NSString *p, char *h, int hl, char *bd) {
  if([p isEqualToString:@"/api/klog"]){sendRes(fd,200,"text/plain;charset=utf-8",[sysStr("kern.tulip.klog") dataUsingEncoding:4]);close(fd);return YES;}
  if([p isEqualToString:@"/api/oc"]){sendRes(fd,200,"text/plain;charset=utf-8",[sysStr("kern.tulip.oc_state") dataUsingEncoding:4]);close(fd);return YES;}
  if([p hasPrefix:@"/api/cell"]){
    NSRange cr=[p rangeOfString:@"ctl="];
    if(cr.location!=NSNotFound){int v=atoi([p substringFromIndex:cr.location+4].UTF8String); sysctlbyname("kern.tulip.cell_ctl",NULL,NULL,&v,sizeof(v)); usleep(80000);}
    NSRange ar=[p rangeOfString:@"apn="];
    if(ar.location!=NSNotFound){NSString *av=[[p substringFromIndex:ar.location+4] componentsSeparatedByString:@"&"].firstObject.stringByRemovingPercentEncoding?:@""; const char *cs=av.UTF8String; sysctlbyname("kern.tulip.cell_apn_set",NULL,NULL,(void*)cs,strlen(cs)); usleep(80000);}
    sendRes(fd,200,"text/plain;charset=utf-8",[cellSnapshot() dataUsingEncoding:4]);close(fd);return YES;
  }
  if(!strcmp(m,"GET")&&[p isEqualToString:@"/api/chat"]){if(!gChat)gChat=[NSMutableArray array]; NSData *d; @synchronized(gChat){d=[NSJSONSerialization dataWithJSONObject:gChat options:0 error:nil];} sendRes(fd,200,"application/json",d);close(fd);return YES;}
  if(!strcmp(m,"GET")&&[p isEqualToString:@"/api/clip"]){__block NSString *c=@""; dispatch_sync(dispatch_get_main_queue(),^{c=UIPasteboard.generalPasteboard.string?:@"";}); sendRes(fd,200,"text/plain;charset=utf-8",[c dataUsingEncoding:4]);close(fd);return YES;}
  if(!strcmp(m,"POST")&&([p hasPrefix:@"/api/chat"]||[p hasPrefix:@"/api/clip"])){
    char *cl=strcasestr(h,"Content-Length:"); int nd=cl?atoi(cl+15):0; if(nd>65536)nd=65536;
    NSMutableData *md=[NSMutableData data]; bd+=4; int gt=hl-(int)(bd-h); if(gt>0)[md appendBytes:bd length:gt];
    char tb[4096]; while((int)md.length<nd){ssize_t n=read(fd,tb,sizeof(tb)); if(n<=0)break; [md appendBytes:tb length:n];}
    NSString *tx=[[NSString alloc]initWithData:md encoding:4]?:@"";
    if([p hasPrefix:@"/api/clip"]||[p containsString:@"copy=1"]) dispatch_async(dispatch_get_main_queue(),^{UIPasteboard.generalPasteboard.string=tx;});
    if([p hasPrefix:@"/api/chat"]) addChat(@"PC",tx);
    sendRes(fd,200,"text/plain",[@"OK" dataUsingEncoding:4]); close(fd); return YES;
  }
  return NO;
}
@interface ChatVC : UIViewController
@property UITextView *cv; @property UITextField *tf; @property NSTimer *tm;
@end
@implementation ChatVC
- (void)viewDidLoad {
  [super viewDidLoad]; self.view.backgroundColor=TRGB(12,12,16);
  UIStackView *s=[UIStackView new]; s.axis=1; s.spacing=8; s.translatesAutoresizingMaskIntoConstraints=NO;
  [self.view addSubview:s]; UILayoutGuide *g=self.view.safeAreaLayoutGuide;
  [NSLayoutConstraint activateConstraints:@[[s.topAnchor constraintEqualToAnchor:g.topAnchor constant:8],[s.bottomAnchor constraintEqualToAnchor:g.bottomAnchor constant:-8],[s.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:12],[s.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-12]]];
  self.cv=[UITextView new]; self.cv.editable=NO; self.cv.backgroundColor=TRGB(18,18,24); self.cv.layer.cornerRadius=10;
  self.cv.textColor=UIColor.whiteColor; self.cv.font=[UIFont monospacedSystemFontOfSize:13 weight:0];
  self.tf=[UITextField new]; self.tf.backgroundColor=TRGB(26,26,34); self.tf.textColor=UIColor.whiteColor;
  self.tf.placeholder=@"PC'ye mesaj yaz..."; self.tf.borderStyle=3; [self.tf.heightAnchor constraintEqualToConstant:40].active=YES;
  UIStackView *r=[[UIStackView alloc]initWithArrangedSubviews:@[mkBtn(@"Gonder",TRGB(10,132,255),self,@selector(go)),mkBtn(@"Pano",TRGB(48,209,88),self,@selector(cp)),mkBtn(@"Kopyala",TRGB(55,55,70),self,@selector(gp)),mkBtn(@"X",TRGB(90,30,30),self,@selector(cls))]];
  r.distribution=1; r.spacing=6; for(id v in @[self.cv,self.tf,r])[s addArrangedSubview:v];
  [self ref]; self.tm=[NSTimer scheduledTimerWithTimeInterval:1.5 target:self selector:@selector(ref) userInfo:nil repeats:YES];
}
- (void)ref { NSMutableString *o=[NSMutableString new]; @synchronized(gChat){for(NSDictionary *d in gChat)[o appendFormat:@"[%@] %@: %@\n",d[@"t"],d[@"s"],d[@"m"]];} self.cv.text=o.length?o:@"PC tarayicida :8080 acip yaz..."; }
- (void)go { if(self.tf.text.length){addChat(@"iPhone",self.tf.text); self.tf.text=@""; [self ref];} }
- (void)cp { NSString *p=UIPasteboard.generalPasteboard.string; if(p.length){addChat(@"iPhone",p); [self ref];} }
- (void)gp { @synchronized(gChat){for(NSDictionary *d in gChat.reverseObjectEnumerator)if([d[@"s"] isEqualToString:@"PC"]){UIPasteboard.generalPasteboard.string=d[@"m"];break;}} }
- (void)cls { [self.tm invalidate]; [self dismissViewControllerAnimated:YES completion:nil]; }
@end
