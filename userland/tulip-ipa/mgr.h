static UILabel *gPcBadge;
static void pcConnected(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!gPcBadge) return;
        gPcBadge.text=@"● PC BAGLANDI  (Web Panel Aktif)";
        gPcBadge.textColor=TRGB(48,209,88);
    });
}
static void showAppMgr(UIViewController *vc, void (^onLog)(NSString *)) {
    NSString *dir=@"/private/var/mobile/Applications"; NSFileManager *fm=NSFileManager.defaultManager;
    UIAlertController *ac=[UIAlertController alertControllerWithTitle:@"Kurulu Uygulamalar" message:@"Ac veya sil" preferredStyle:0];
    for (NSString *f in [fm contentsOfDirectoryAtPath:dir error:nil]) {
        if (![f hasSuffix:@".app"]) continue;
        NSString *p=[dir stringByAppendingPathComponent:f];
        NSDictionary *pl=[NSDictionary dictionaryWithContentsOfFile:[p stringByAppendingPathComponent:@"Info.plist"]];
        NSString *bid=pl[@"CFBundleIdentifier"]?:@"", *nm=pl[@"CFBundleDisplayName"]?:pl[@"CFBundleName"]?:f;
        [ac addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"%@ (%@)",nm,bid] style:0 handler:^(id a){
            UIAlertController *m=[UIAlertController alertControllerWithTitle:nm message:bid preferredStyle:0];
            [m addAction:[UIAlertAction actionWithTitle:@"Ac" style:0 handler:^(id x){
                id ws=((id(*)(id,SEL))objc_msgSend)(NSClassFromString(@"LSApplicationWorkspace"),NSSelectorFromString(@"defaultWorkspace"));
                ((BOOL(*)(id,SEL,id))objc_msgSend)(ws,NSSelectorFromString(@"openApplicationWithBundleID:"),bid);
            }]];
            [m addAction:[UIAlertAction actionWithTitle:@"Sil" style:2 handler:^(id x){
                [fm removeItemAtPath:p error:nil]; onLog([NSString stringWithFormat:@"\nSilindi: %@\n",f]);
            }]];
            [m addAction:[UIAlertAction actionWithTitle:@"Iptal" style:1 handler:nil]];
            [vc presentViewController:m animated:YES completion:nil];
        }]];
    }
    [ac addAction:[UIAlertAction actionWithTitle:@"Kapat" style:1 handler:nil]];
    [vc presentViewController:ac animated:YES completion:nil];
}
