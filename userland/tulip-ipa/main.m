#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/message.h>
static BOOL regApp(NSString *path, NSString *ty);
#import <sys/stat.h>
#import <zlib.h>

static uint16_t u16(const uint8_t *p) { return (uint16_t)p[0] | ((uint16_t)p[1] << 8); }
static uint32_t u32(const uint8_t *p) {
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}
static NSData *inflateRaw(const uint8_t *src, size_t slen, size_t dlen) {
    NSMutableData *out = [NSMutableData dataWithLength:dlen];
    z_stream z = {0};
    z.next_in = (Bytef *)src; z.avail_in = (uInt)slen;
    z.next_out = out.mutableBytes; z.avail_out = (uInt)dlen;
    if (inflateInit2(&z, -MAX_WBITS) != Z_OK) return nil;
    int r = inflate(&z, Z_FINISH);
    inflateEnd(&z);
    return (r == Z_STREAM_END || r == Z_OK) ? out : nil;
}
static NSString *installIPA(NSURL *url, NSMutableString *log) {
    [url startAccessingSecurityScopedResource];
    NSData *d = [NSData dataWithContentsOfURL:url];
    [url stopAccessingSecurityScopedResource];
    if (d.length < 22) { [log appendString:@"ERR: empty/invalid IPA\n"]; return nil; }
    const uint8_t *b = d.bytes; size_t len = d.length;
    ssize_t eocd = -1;
    for (ssize_t i = (ssize_t)len - 22; i >= 0 && i >= (ssize_t)len - 65557; i--)
        if (u32(b + i) == 0x06054b50) { eocd = i; break; }
    if (eocd < 0) { [log appendString:@"ERR: ZIP EOCD not found\n"]; return nil; }
    uint16_t cnt = u16(b + eocd + 10);
    size_t off = u32(b + eocd + 16), files = 0;
    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *appRoot = nil;
    for (uint16_t k = 0; k < cnt && off + 46 <= len; k++) {
        if (u32(b + off) != 0x02014b50) break;
        uint16_t meth = u16(b + off + 10), nl = u16(b + off + 28), xl = u16(b + off + 30), cl = u16(b + off + 32);
        uint32_t csz = u32(b + off + 20), usz = u32(b + off + 24), lo = u32(b + off + 42);
        if (off + 46 + nl > len) break;
        NSString *name = [[NSString alloc] initWithBytes:b + off + 46 length:nl encoding:NSUTF8StringEncoding];
        off += 46 + nl + xl + cl;
        if (![name hasPrefix:@"Payload/"] || [name containsString:@".."]) continue;
        NSString *rel = [name substringFromIndex:8];
        NSRange r = [rel rangeOfString:@".app/"];
        if (r.location == NSNotFound) continue;
        if (!appRoot) { appRoot = [@"/private/var/mobile/Applications" stringByAppendingPathComponent:[rel substringToIndex:r.location + 4]]; [fm removeItemAtPath:appRoot error:nil]; }
        NSString *dst = [@"/private/var/mobile/Applications" stringByAppendingPathComponent:rel];
        if ([name hasSuffix:@"/"]) { [fm createDirectoryAtPath:dst withIntermediateDirectories:YES attributes:nil error:nil]; continue; }
        if (lo + 30 > len || u32(b + lo) != 0x04034b50) continue;
        size_t doff = lo + 30 + u16(b + lo + 26) + u16(b + lo + 28);
        if (doff + csz > len || (meth == 0 && usz != csz)) continue;
        NSData *fd = (meth == 0) ? [NSData dataWithBytes:b + doff length:usz] : (meth == 8 ? inflateRaw(b + doff, csz, usz) : nil);
        if (!fd) continue;
        [fm createDirectoryAtPath:dst.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
        [fd writeToFile:dst atomically:NO];
        if ([dst hasSuffix:@".dylib"]) chmod(dst.fileSystemRepresentation, 0755);
        files++;
    }
    if (!appRoot) { [log appendString:@"ERR: no Payload/*.app\n"]; return nil; }
    NSDictionary *info = [NSDictionary dictionaryWithContentsOfFile:[appRoot stringByAppendingPathComponent:@"Info.plist"]];
    NSString *exe = info[@"CFBundleExecutable"], *bid = info[@"CFBundleIdentifier"] ?: @"?";
    if (exe) chmod([appRoot stringByAppendingPathComponent:exe].fileSystemRepresentation, 0755);
    [log appendFormat:@"Extracted %zu files -> %@\nBundleID: %@\n", files, appRoot, bid];
    NSError *err = nil; BOOL ok = ([NSFileManager.defaultManager removeItemAtPath:[appRoot stringByAppendingPathComponent:@"embedded.mobileprovision"] error:nil], regApp(appRoot, @"System"));
    [log appendFormat:@"Register: %@ %@\n", ok ? @"OK" : @"FAIL", err ? err.localizedDescription : @""];
    return ok ? bid : nil;
}
#import "web.h"
@interface VC : UIViewController <UIDocumentPickerDelegate>
@property (nonatomic, strong) UITextView *tv;
@property (nonatomic, strong) NSString *lastBid;
@end
@implementation VC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    UIButton *b1 = [UIButton buttonWithType:UIButtonTypeSystem];
    [b1 setTitle:@"Select .ipa File" forState:UIControlStateNormal];
    b1.titleLabel.font = [UIFont boldSystemFontOfSize:18];
    b1.backgroundColor = UIColor.systemBlueColor; [b1 setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    b1.layer.cornerRadius = 10; b1.frame = CGRectMake(20, 70, self.view.bounds.size.width - 40, 50);
    [b1 addTarget:self action:@selector(pick) forControlEvents:UIControlEventTouchUpInside];
    UIButton *b2 = [UIButton buttonWithType:UIButtonTypeSystem];
    [b2 setTitle:@"Launch Last Installed" forState:UIControlStateNormal];
    b2.frame = CGRectMake(20, 130, self.view.bounds.size.width - 40, 40);
    [b2 addTarget:self action:@selector(launch) forControlEvents:UIControlEventTouchUpInside];
    self.tv = [[UITextView alloc] initWithFrame:CGRectMake(16, 180, self.view.bounds.size.width - 32, self.view.bounds.size.height - 200)];
    self.tv.editable = NO; self.tv.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    self.tv.text = [NSString stringWithFormat:@"TulipIPA v2\nWeb UI: http://%@:8080\n\n", wifiIP()];
    gOnLog = ^(NSString *m){ self.tv.text = [self.tv.text stringByAppendingString:m]; };
    startWebServer();
    [self.view addSubview:b1]; [self.view addSubview:b2]; [self.view addSubview:self.tv];
}
- (void)pick {
    NSMutableArray<NSURL *> *found = [NSMutableArray array]; NSFileManager *fm = NSFileManager.defaultManager;
    NSMutableArray *dirs = [NSMutableArray arrayWithArray:@[@"/private/var/mobile/Downloads", @"/private/var/mobile/Documents", @"/private/var/mobile/Media/Downloads", @"/private/var/tmp"]];
    for (NSString *base in @[@"/private/var/mobile/Containers/Shared/AppGroup", @"/private/var/mobile/Containers/Data/Application"]) {
        for (NSString *g in [fm contentsOfDirectoryAtPath:base error:nil]) {
            NSString *b = [base stringByAppendingPathComponent:g];
            for (NSString *sub in @[@"File Provider Storage", @"File Provider Storage/Downloads", @"Documents", @"Documents/Downloads"])
                [dirs addObject:[b stringByAppendingPathComponent:sub]];
        }
    }
    for (NSString *d in dirs) for (NSString *f in [fm contentsOfDirectoryAtPath:d error:nil])
        if ([f.pathExtension.lowercaseString isEqualToString:@"ipa"]) [found addObject:[NSURL fileURLWithPath:[d stringByAppendingPathComponent:f]]];
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"Select .ipa" message:[NSString stringWithFormat:@"Found %lu .ipa(s)", (unsigned long)found.count] preferredStyle:0];
    for (NSURL *u in found) [ac addAction:[UIAlertAction actionWithTitle:u.lastPathComponent style:0 handler:^(UIAlertAction *a){ [self documentPicker:(id)nil didPickDocumentsAtURLs:@[u]]; }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Download from URL..." style:0 handler:^(UIAlertAction *a){
        UIAlertController *ua = [UIAlertController alertControllerWithTitle:@"IPA URL" message:nil preferredStyle:1];
        [ua addTextFieldWithConfigurationHandler:^(UITextField *tf){ tf.placeholder = @"https://.../app.ipa"; }];
        [ua addAction:[UIAlertAction actionWithTitle:@"Install" style:0 handler:^(UIAlertAction *x){
            NSURL *u = [NSURL URLWithString:ua.textFields.firstObject.text]; if (!u) return;
            self.tv.text = [self.tv.text stringByAppendingFormat:@"\nDownloading %@...\n", u.lastPathComponent];
            [[NSURLSession.sharedSession downloadTaskWithURL:u completionHandler:^(NSURL *loc, NSURLResponse *r, NSError *e){
                if (!loc) { dispatch_async(dispatch_get_main_queue(), ^{ self.tv.text = [self.tv.text stringByAppendingFormat:@"DL err: %@\n", e.localizedDescription]; }); return; }
                NSURL *dst = [NSURL fileURLWithPath:@"/private/var/tmp/dl.ipa"]; [fm removeItemAtURL:dst error:nil]; [fm copyItemAtURL:loc toURL:dst error:nil];
                dispatch_async(dispatch_get_main_queue(), ^{ [self documentPicker:(id)nil didPickDocumentsAtURLs:@[dst]]; });
            }] resume];
        }]];
        [ua addAction:[UIAlertAction actionWithTitle:@"Cancel" style:1 handler:nil]];
        [self presentViewController:ua animated:YES completion:nil];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Cancel" style:1 handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)c didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *u = urls.firstObject; if (!u) return;
    self.tv.text = [self.tv.text stringByAppendingFormat:@"\nInstalling %@...\n", u.lastPathComponent];
    dispatch_async(dispatch_get_global_queue(0, 0), ^{
        NSMutableString *l = [NSMutableString string];
        NSString *bid = installIPA(u, l);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (bid) self.lastBid = bid;
            self.tv.text = [self.tv.text stringByAppendingString:l];
        });
    });
}
- (void)launch {
    if (!self.lastBid) return;
    id ws = ((id(*)(id,SEL))objc_msgSend)(NSClassFromString(@"LSApplicationWorkspace"), NSSelectorFromString(@"defaultWorkspace"));
    ((BOOL(*)(id,SEL,id))objc_msgSend)(ws, NSSelectorFromString(@"openApplicationWithBundleID:"), self.lastBid);
}
@end
@interface AppD : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation AppD
- (BOOL)application:(UIApplication *)a didFinishLaunchingWithOptions:(NSDictionary *)o {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [VC new]; [self.window makeKeyAndVisible]; return YES;
}
@end
static BOOL regApp(NSString *path, NSString *ty) {
    NSMutableDictionary *d = [NSMutableDictionary dictionaryWithContentsOfFile:[path stringByAppendingPathComponent:@"Info.plist"]];
    if (!d) return NO;
    d[@"ApplicationType"] = ty; d[@"Path"] = path; d[@"BundleName"] = path.lastPathComponent;
    d[@"CodeInfoIdentifier"] = d[@"CFBundleIdentifier"] ?: @"com.tulip.app";
    d[@"IsDemotedApp"] = @NO; d[@"IsUpgradeable"] = @NO;
    id ws = ((id(*)(id,SEL))objc_msgSend)(NSClassFromString(@"LSApplicationWorkspace"), NSSelectorFromString(@"defaultWorkspace"));
    return ((BOOL(*)(id,SEL,id))objc_msgSend)(ws, NSSelectorFromString(@"registerApplicationDictionary:"), d);
}
int main(int argc, char **argv) { @autoreleasepool {
    if (argc > 1 && !strcmp(argv[1], "--register")) {
        BOOL ok = regApp(@"/Applications/TulipIPA.app", @"System");
        FILE *f = fopen("/dev/console", "w"); if (f) { fprintf(f, "TULIP_IPA_REG ok=%d\n", ok); fclose(f); }
        if (ok) [@"1" writeToFile:@"/private/var/db/.tulip-ipa-reg" atomically:YES encoding:4 error:nil];
        return ok ? 0 : 1;
    }
    return UIApplicationMain(argc, argv, nil, @"AppD");
} }
