#define TRGB(r,g,b) [UIColor colorWithRed:(r)/255.0 green:(g)/255.0 blue:(b)/255.0 alpha:1]
static UILabel *gPcBadge;
static UIButton *mkBtn(NSString *t, UIColor *bg, id tgt, SEL act) {
    UIButton *b=[UIButton buttonWithType:1]; [b setTitle:t forState:0];
    b.titleLabel.font=[UIFont boldSystemFontOfSize:14]; b.backgroundColor=bg;
    [b setTitleColor:UIColor.whiteColor forState:0]; b.layer.cornerRadius=12;
    [b.heightAnchor constraintEqualToConstant:44].active=YES;
    [b addTarget:tgt action:act forControlEvents:64]; return b;
}
static UITextView *setupTulipUI(UIViewController *vc, NSString *url, SEL pS, SEL lS, SEL cS, SEL cpS) {
    vc.view.backgroundColor=TRGB(10,10,14); UIApplication.sharedApplication.idleTimerDisabled=YES;
    UIStackView *st=[UIStackView new]; st.axis=1; st.spacing=10; st.translatesAutoresizingMaskIntoConstraints=NO;
    [vc.view addSubview:st]; UILayoutGuide *g=vc.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[[st.topAnchor constraintEqualToAnchor:g.topAnchor constant:8],[st.bottomAnchor constraintEqualToAnchor:g.bottomAnchor constant:-10],[st.leadingAnchor constraintEqualToAnchor:vc.view.leadingAnchor constant:14],[st.trailingAnchor constraintEqualToAnchor:vc.view.trailingAnchor constant:-14]]];
    UILabel *hd=[UILabel new]; hd.text=@"TulipIPA v2   LIVE :8080"; hd.textColor=UIColor.whiteColor; hd.font=[UIFont monospacedSystemFontOfSize:18 weight:UIFontWeightBold]; [st addArrangedSubview:hd];
    UIView *c=[UIView new]; c.backgroundColor=TRGB(22,22,28); c.layer.cornerRadius=14;
    UIStackView *cs=[UIStackView new]; cs.axis=1; cs.spacing=6; cs.translatesAutoresizingMaskIntoConstraints=NO; [c addSubview:cs];
    [NSLayoutConstraint activateConstraints:@[[cs.topAnchor constraintEqualToAnchor:c.topAnchor constant:12],[cs.bottomAnchor constraintEqualToAnchor:c.bottomAnchor constant:-12],[cs.leadingAnchor constraintEqualToAnchor:c.leadingAnchor constant:14],[cs.trailingAnchor constraintEqualToAnchor:c.trailingAnchor constant:-14]]];
    gPcBadge=[UILabel new]; gPcBadge.text=@"○ PC Bekleniyor (Ekran acik)"; gPcBadge.textColor=TRGB(255,214,10); gPcBadge.font=[UIFont boldSystemFontOfSize:12]; [cs addArrangedSubview:gPcBadge]; gPcBadge=[UILabel new]; gPcBadge.text=@"○ PC Bekleniyor (Ekran acik)"; gPcBadge.textColor=TRGB(255,214,10); gPcBadge.font=[UIFont boldSystemFontOfSize:12]; [cs addArrangedSubview:gPcBadge]; UILabel *ul=[UILabel new]; ul.text=url; ul.textColor=TRGB(100,210,255); ul.font=[UIFont monospacedSystemFontOfSize:15 weight:UIFontWeightBold];
    UILabel *sb=[UILabel new]; sb.text=@"1. Ayni Wi-Fi  2. PC tarayicida ac  3. .ipa surukle-birak"; sb.textColor=TRGB(160,165,175); sb.font=[UIFont systemFontOfSize:11];
    for (id v in @[ul,sb,mkBtn(@"Adresi Kopyala",TRGB(36,38,48),vc,cpS)]) [cs addArrangedSubview:v];
    [st addArrangedSubview:c]; [st addArrangedSubview:mkBtn(@"Select .ipa File / URL",TRGB(10,132,255),vc,pS)];
    UIStackView *r=[[UIStackView alloc] initWithArrangedSubviews:@[mkBtn(@"Uygulamalar",TRGB(34,36,46),vc,lS),mkBtn(@"Messenger",TRGB(36,150,72),vc,@selector(openChat)),mkBtn(@"Dosyalar",TRGB(130,80,220),vc,@selector(openFiles))]];
    r.distribution=1; r.spacing=8; [st addArrangedSubview:r];
    UITextView *tv=[UITextView new]; tv.editable=NO; tv.backgroundColor=TRGB(16,16,22); tv.layer.cornerRadius=12;
    tv.textColor=TRGB(210,220,230); tv.font=[UIFont monospacedSystemFontOfSize:11.5 weight:0];
    tv.textContainerInset=UIEdgeInsetsMake(10,10,10,10); [st addArrangedSubview:tv]; return tv;
}
