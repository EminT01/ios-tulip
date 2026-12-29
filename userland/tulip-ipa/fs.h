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
