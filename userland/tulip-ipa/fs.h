static BOOL handleFSAPI(int fd, const char *m, NSString *p, char *h, int hl, char *bd) {
  NSFileManager *fm = NSFileManager.defaultManager;
  if ([p hasPrefix:@"/api/fs/ls"]) {
    NSString *d = qval(p); if (!d.length) d = @"/private/var/mobile";
    NSArray *it = [[fm contentsOfDirectoryAtPath:d error:nil] sortedArrayUsingSelector:@selector(compare:)];
    NSMutableArray *a = [NSMutableArray array];
    for (NSString *n in it) {
      BOOL isD = NO; NSString *fp = [d stringByAppendingPathComponent:n];
      [fm fileExistsAtPath:fp isDirectory:&isD];
      [a addObject:@{@"n":n,@"d":@(isD),@"s":@([fm attributesOfItemAtPath:fp error:nil].fileSize)}];
    }
    sendRes(fd,200,"application/json",[NSJSONSerialization dataWithJSONObject:a options:0 error:nil]?:[@"[]" dataUsingEncoding:4]);
    close(fd); return YES;
  }
  if ([p hasPrefix:@"/api/fs/get"]) {
    NSString *fp = qval(p); int ifd = open(fp.UTF8String, O_RDONLY);
    if (ifd < 0) { sendRes(fd,404,"text/plain",[@"Not found" dataUsingEncoding:4]); close(fd); return YES; }
    long long sz = (long long)[fm attributesOfItemAtPath:fp error:nil].fileSize;
    char hdr[512]; int n = snprintf(hdr, sizeof(hdr), "HTTP/1.1 200 OK\r\nContent-Type: application/octet-stream\r\nContent-Disposition: attachment; filename=\"%s\"\r\nContent-Length: %lld\r\nConnection: close\r\n\r\n", fp.lastPathComponent.UTF8String, sz);
    write(fd, hdr, n); char *b = malloc(65536); ssize_t r;
    while ((r = read(ifd, b, 65536)) > 0) write(fd, b, (size_t)r);
    free(b); close(ifd); close(fd); return YES;
  }
  if (!strcmp(m,"POST") && [p hasPrefix:@"/api/fs/put"]) {
    NSString *fp=qval(p); char *cl=strcasestr(h,"Content-Length:"); long long nd=cl?atoll(cl+15):0;
    int of=open(fp.UTF8String,O_WRONLY|O_CREAT|O_TRUNC,0644);
    bd+=4; long long gt=hl-(bd-h); if(of>=0&&gt>0)write(of,bd,(size_t)gt);
    char *b=malloc(65536); ssize_t r;
    while(of>=0&&gt<nd&&(r=read(fd,b,65536))>0){write(of,b,(size_t)r);gt+=r;}
    free(b); if(of>=0)close(of);
    sendRes(fd,of>=0?200:500,"text/plain",[of>=0?@"OK":@"ERR" dataUsingEncoding:4]); close(fd); return YES;
  }
  if ([p hasPrefix:@"/api/fs/rm"]) {
    NSString *fp=qval(p); BOOL ok=fp.length>5&&[fm removeItemAtPath:fp error:nil];
    sendRes(fd,ok?200:400,"text/plain",[ok?@"OK":@"ERR" dataUsingEncoding:4]); close(fd); return YES;
  }
  return NO;
}
@interface FilesVC : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property NSString *dir; @property NSArray *it; @property UITableView *tb; @property UILabel *pl;
@end
@implementation FilesVC
- (void)viewDidLoad {
  [super viewDidLoad]; self.view.backgroundColor=TRGB(12,12,16);
  UIStackView *s=[UIStackView new]; s.axis=1; s.spacing=8; s.translatesAutoresizingMaskIntoConstraints=NO;
  [self.view addSubview:s]; UILayoutGuide *g=self.view.safeAreaLayoutGuide;
  [NSLayoutConstraint activateConstraints:@[[s.topAnchor constraintEqualToAnchor:g.topAnchor constant:6],[s.bottomAnchor constraintEqualToAnchor:g.bottomAnchor constant:-6],[s.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:12],[s.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-12]]];
  self.dir=@"/private/var/mobile"; self.pl=[UILabel new]; self.pl.textColor=TRGB(100,210,255); self.pl.font=[UIFont monospacedSystemFontOfSize:12 weight:1];
  UIStackView *r=[[UIStackView alloc]initWithArrangedSubviews:@[mkBtn(@"Ust",TRGB(40,44,56),self,@selector(up)),mkBtn(@"/",TRGB(40,44,56),self,@selector(rt)),mkBtn(@"X",TRGB(90,30,30),self,@selector(cls))]];
  r.distribution=1; r.spacing=6; self.tb=[UITableView new]; self.tb.backgroundColor=TRGB(18,18,24); self.tb.layer.cornerRadius=10; self.tb.dataSource=self; self.tb.delegate=self;
  for(id v in @[self.pl,r,self.tb])[s addArrangedSubview:v]; [self ref];
}
- (void)ref { self.pl.text=self.dir; self.it=[[NSFileManager.defaultManager contentsOfDirectoryAtPath:self.dir error:nil] sortedArrayUsingSelector:@selector(compare:)]?:@[]; [self.tb reloadData]; }
- (void)up { self.dir=[self.dir stringByDeletingLastPathComponent]?:@"/"; if(!self.dir.length)self.dir=@"/"; [self ref]; }
- (void)rt { self.dir=@"/"; [self ref]; }
- (void)cls { [self dismissViewControllerAnimated:YES completion:nil]; }
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s { return self.it.count; }
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)ip {
  UITableViewCell *c=[t dequeueReusableCellWithIdentifier:@"f"]?:[[UITableViewCell alloc]initWithStyle:0 reuseIdentifier:@"f"];
  NSString *n=self.it[ip.row], *fp=[self.dir stringByAppendingPathComponent:n]; BOOL d=NO;
  [NSFileManager.defaultManager fileExistsAtPath:fp isDirectory:&d];
  c.backgroundColor=UIColor.clearColor; c.textLabel.font=[UIFont monospacedSystemFontOfSize:13 weight:0];
  c.textLabel.textColor=d?TRGB(100,180,255):UIColor.whiteColor;
  c.textLabel.text=d?[NSString stringWithFormat:@"[D] %@",n]:n; return c;
}
- (void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)ip {
  [t deselectRowAtIndexPath:ip animated:YES]; NSString *fp=[self.dir stringByAppendingPathComponent:self.it[ip.row]]; BOOL d=NO;
  [NSFileManager.defaultManager fileExistsAtPath:fp isDirectory:&d]; if(d){self.dir=fp;[self ref];return;}
  UIAlertController *a=[UIAlertController alertControllerWithTitle:fp.lastPathComponent message:fp preferredStyle:0];
  [a addAction:[UIAlertAction actionWithTitle:@"Oku" style:0 handler:^(UIAlertAction *x){
    NSString *tx=[NSString stringWithContentsOfFile:fp encoding:4 error:nil]?:@"(Ikili dosya)";
    if(tx.length>3000)tx=[tx substringToIndex:3000];
    UIAlertController *v=[UIAlertController alertControllerWithTitle:fp.lastPathComponent message:tx preferredStyle:1];
    [v addAction:[UIAlertAction actionWithTitle:@"OK" style:1 handler:nil]]; [self presentViewController:v animated:YES completion:nil];
  }]];
  [a addAction:[UIAlertAction actionWithTitle:@"Yolu Kopyala" style:0 handler:^(UIAlertAction *x){UIPasteboard.generalPasteboard.string=fp;}]];
  [a addAction:[UIAlertAction actionWithTitle:@"Sil" style:2 handler:^(UIAlertAction *x){if(fp.length>5)[NSFileManager.defaultManager removeItemAtPath:fp error:nil];[self ref];}]];
  [a addAction:[UIAlertAction actionWithTitle:@"Iptal" style:1 handler:nil]];
  [self presentViewController:a animated:YES completion:nil];
}
@end
