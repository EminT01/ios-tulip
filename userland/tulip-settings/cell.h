static NSString *cellLogText(void) {
  char cs[512]="", cl[4096]=""; size_t l1=511, l2=4095;
  int o1=sysctlbyname("kern.tulip.cell_state",cs,&l1,NULL,0);
  int o2=sysctlbyname("kern.tulip.cell_log",cl,&l2,NULL,0);
  return (!o1||!o2)?[NSString stringWithFormat:@"%s\n\n%s",cs,cl]:@"4G log icin 2027/2046 kernel gerekli.";
}
static NSString *cellStateText(void) {
  char st[512]=""; size_t sl=511;
  return (!sysctlbyname("kern.tulip.cell_state",st,&sl,NULL,0)&&st[0])?@(st):@"4G: pasif / sysctl yok";
}
static void cellSetApnUI(UIViewController *vc, void(^done)(void)) {
  UIAlertController *al=[UIAlertController alertControllerWithTitle:@"APN Ayarla" message:nil preferredStyle:1];
  [al addTextFieldWithConfigurationHandler:^(UITextField *f){
    f.text=sysGetS("kern.tulip.cellular_apn")?:@"internet"; f.autocapitalizationType=0;
  }];
  [al addAction:[UIAlertAction actionWithTitle:@"Iptal" style:1 handler:nil]];
  [al addAction:[UIAlertAction actionWithTitle:@"Kaydet" style:0 handler:^(id _){
    NSString *v=al.textFields.firstObject.text?:@"";
    sysctlbyname("kern.tulip.cell_apn_set",NULL,NULL,(void*)v.UTF8String,strlen(v.UTF8String));
    if(done) done();
  }]];
  [vc presentViewController:al animated:YES completion:nil];
}
