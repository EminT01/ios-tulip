#import <arpa/inet.h>
#import <ifaddrs.h>
#import <mach/mach.h>
#import <netinet/in.h>
#import <sys/socket.h>
#import <sys/sysctl.h>
#import <fcntl.h>
#import <unistd.h>
static NSMutableString *gWebLog;
static void (^gOnLog)(NSString *);
static void wlog(NSString *s) {
  @synchronized(gWebLog) {
    [gWebLog appendString:s];
    if (gWebLog.length > 32768) [gWebLog deleteCharactersInRange:NSMakeRange(0, gWebLog.length - 24576)];
  }
  if (gOnLog) dispatch_async(dispatch_get_main_queue(), ^{ gOnLog(s); });
}
static NSString *wifiIP(void) {
  struct ifaddrs *a = NULL; if (getifaddrs(&a) != 0) return @"127.0.0.1";
  NSString *ip = @"127.0.0.1";
  for (struct ifaddrs *p = a; p; p = p->ifa_next) {
    if (!p->ifa_addr || p->ifa_addr->sa_family != AF_INET) continue;
    if (!strcmp(p->ifa_name, "en0")) {
      char b[INET_ADDRSTRLEN]; inet_ntop(AF_INET, &((struct sockaddr_in *)p->ifa_addr)->sin_addr, b, sizeof(b));
      ip = @(b); break;
    }
  }
  freeifaddrs(a); return ip;
}
static void sendRes(int fd, int code, const char *ct, NSData *body) {
  char h[256];
  int hl = snprintf(h, sizeof(h), "HTTP/1.1 %d OK\r\nContent-Type: %s\r\nContent-Length: %lu\r\nConnection: close\r\n\r\n", code, ct, (unsigned long)body.length);
  write(fd, h, hl); if (body.length) write(fd, body.bytes, body.length);
}
static NSString *cellSnapshot(void);
#import "chat.h"
static NSData *apiStatus(void) {
  UIDevice *dev = UIDevice.currentDevice; dev.batteryMonitoringEnabled = YES;
  vm_statistics64_data_t vm; mach_msg_type_number_t c = HOST_VM_INFO64_COUNT;
  host_statistics64(mach_host_self(), HOST_VM_INFO64, (host_info64_t)&vm, &c);
  long freeMB = (long)((vm.free_count + vm.inactive_count) * vm_page_size / 1048576);
  char ba[1024] = ""; size_t bl = sizeof(ba); sysctlbyname("kern.bootargs", ba, &bl, NULL, 0);
  char cs[512] = ""; size_t csl = sizeof(cs); sysctlbyname("kern.tulip.cell_state", cs, &csl, NULL, 0);
  int ss = socket(AF_INET, SOCK_STREAM, 0); struct sockaddr_in sa = {0}; sa.sin_family = AF_INET; sa.sin_port = htons(8099); inet_pton(AF_INET, "127.0.0.1", &sa.sin_addr);
  BOOL sapOK = (ss >= 0 && connect(ss, (struct sockaddr *)&sa, sizeof(sa)) == 0); if (ss >= 0) close(ss);
  NSDictionary *d = @{@"ip": wifiIP(), @"bat": @((int)(dev.batteryLevel * 100)), @"freeMB": @(freeMB), @"sapd": @(sapOK), @"cell": @(cs), @"bootargs": @(ba)};
  return [NSJSONSerialization dataWithJSONObject:d options:0 error:nil];
}
static NSData *apiApps(void) {
  NSMutableArray *arr = [NSMutableArray array]; NSFileManager *fm = NSFileManager.defaultManager;
  NSString *dir = @"/private/var/mobile/Applications";
  for (NSString *f in [fm contentsOfDirectoryAtPath:dir error:nil]) {
    if (![f hasSuffix:@".app"]) continue;
    NSDictionary *p = [NSDictionary dictionaryWithContentsOfFile:[[dir stringByAppendingPathComponent:f] stringByAppendingPathComponent:@"Info.plist"]];
    [arr addObject:@{@"dir": f, @"name": p[@"CFBundleDisplayName"] ?: p[@"CFBundleName"] ?: f, @"bid": p[@"CFBundleIdentifier"] ?: @"?", @"ver": p[@"CFBundleShortVersionString"] ?: @""}];
  }
  return [NSJSONSerialization dataWithJSONObject:arr options:0 error:nil];
}
static NSString *cellSnapshot(void) {
  char cs[512] = ""; size_t csl = sizeof(cs); sysctlbyname("kern.tulip.cell_state", cs, &csl, NULL, 0);
  char cl[4096] = ""; size_t cll = sizeof(cl); sysctlbyname("kern.tulip.cell_log", cl, &cll, NULL, 0);
  return [NSString stringWithFormat:@"=== 4G / LTE Cellular (M1) ===\n%s\n%s\n", cs[0] ? cs : "(kern.tulip.cell_state not present)", cl];
}
static NSData *apiLogs(void) {
  NSMutableString *out = [NSMutableString stringWithString:cellSnapshot()];
  @synchronized(gWebLog) { [out appendString:@"=== TulipIPA Log ===\n"]; [out appendString:gWebLog]; }
  NSFileManager *fm = NSFileManager.defaultManager;
  NSString *cd = @"/private/var/mobile/Library/Logs/CrashReporter";
  NSArray *cs = [[fm contentsOfDirectoryAtPath:cd error:nil] sortedArrayUsingSelector:@selector(compare:)];
  if (cs.count) {
    NSString *last = cs.lastObject;
    [out appendFormat:@"\n=== Latest Crash: %@ ===\n", last];
    NSString *t = [NSString stringWithContentsOfFile:[cd stringByAppendingPathComponent:last] encoding:4 error:nil];
    if (t) [out appendString:t.length > 4000 ? [t substringToIndex:4000] : t];
  }
  return [out dataUsingEncoding:4];
}
static const char *kWebHTML =
"<!doctype html><html><head><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'>"
"<title>TulipIPA v2</title><style>"
"body{font:14px -apple-system,sans-serif;background:#0d1117;color:#e6edf3;max-width:860px;margin:0 auto;padding:16px}"
".c{background:#161b22;border:1px solid #30363d;border-radius:12px;padding:14px;margin:12px 0}"
"#dz{border:2px dashed #58a6ff;border-radius:12px;padding:28px;text-align:center;cursor:pointer}"
"button{background:#238636;color:#fff;border:0;border-radius:6px;padding:6px 12px;cursor:pointer;margin-left:6px}"
".del{background:#da3633}pre{background:#010409;padding:10px;border-radius:8px;overflow:auto;max-height:360px;font-size:12px}"
"</style></head><body><h2>TulipIPA v2 — Wi-Fi Panel</h2><div id=st class=c>Loading...</div>"
"<div class=c><b>PC &harr; iPhone Messenger &amp; Pano</b><div id=cb style='max-height:180px;overflow:auto;margin:8px 0;font-family:monospace;font-size:13px'></div>"
"<input id=cm placeholder='Mesaj yaz (Enter)...' onkeydown='if(event.key==\"Enter\")sendC()' style='width:58%;padding:6px;background:#010409;color:#fff;border:1px solid #30363d;border-radius:6px'>"
"<button onclick=sendC()>Gonder</button><button onclick=getClip()>Pano Cek</button><button onclick=getKlog()>SWEETLOG</button><button onclick=getOC()>OC</button><button onclick=getCell(1)>4G</button><button onclick=getCell(2)>4G Retry</button><button onclick=getCell(10)>IPA</button></div>"
"<div class=c><div id=dz onclick=fi.click()>Drag & Drop .ipa here (or click)</div><input id=fi type=file accept=.ipa hidden><div id=up></div></div>"
"<div class=c><b>Installed Apps</b><div id=apps></div></div>"
"<div class=c><b>Dosya Yoneticisi</b> <input id=fp value=/private/var/mobile style='width:50%;padding:4px;background:#010409;color:#fff;border:1px solid #30363d;border-radius:6px'><button onclick=lsF()>Git</button><button onclick=upD()>Ust</button><button onclick=fu.click()>Yukle</button><input id=fu type=file hidden><div id=fl style='max-height:220px;overflow:auto;margin-top:8px;font:12px monospace'></div></div>"

"<div class=c><b>Live Wi-Fi Logs</b> <button onclick=loadLogs()>Refresh</button><pre id=lg></pre></div>"
"<script>const $=i=>document.getElementById(i);"
"async function loadSt(){const s=await(await fetch('/api/status')).json();"
"$('st').innerHTML=`IP: <b>${s.ip}:8080</b> | Bat: <b>${s.bat}%</b> | Free RAM: <b>${s.freeMB} MB</b> | sapd: <b>${s.sapd?'OK':'DOWN'}</b>`+(s.cell?`<br><span style='color:#58a6ff;font-family:monospace;font-size:12px'>4G: ${s.cell}</span>`:'');}"
"async function loadApps(){const a=await(await fetch('/api/apps')).json();"
"$('apps').innerHTML=a.map(x=>`<div style='margin:6px 0'><b>${x.name}</b> (${x.bid})"
"<button onclick=\"fetch('/api/launch?v='+encodeURIComponent('${x.bid}'))\">Open</button>"
"<button class=del onclick=\"delApp('${x.dir}')\">Del</button></div>`).join('')||'None';}"
"async function delApp(d){if(confirm('Delete '+d+'?')){await fetch('/api/uninstall?v='+encodeURIComponent(d));loadApps();}}"
"async function loadLogs(){$('lg').textContent=await(await fetch('/api/logs')).text();}"
"function send(f){if(!f)return;const x=new XMLHttpRequest();x.open('POST','/api/install');"
"x.upload.onprogress=e=>{$('up').textContent='Uploading '+Math.round(e.loaded*100/e.total)+'%';};"
"x.onload=()=>{$('up').textContent=x.responseText;loadApps();loadLogs();};x.send(f);}"
"function esc(s){return String(s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;');}"
"function cpTxt(t){if(navigator.clipboard&&isSecureContext)return navigator.clipboard.writeText(t);const a=document.createElement('textarea');a.value=t;document.body.appendChild(a);a.select();document.execCommand('copy');a.remove();}"
"async function loadChat(){const a=await(await fetch('/api/chat')).json();$('cb').innerHTML=a.map(x=>`<div>[${x.t}] <b>${esc(x.s)}</b>: ${esc(x.m)}</div>`).join('')||'Mesaj yok';$('cb').scrollTop=$('cb').scrollHeight;}"
"async function sendC(){const v=$('cm').value;if(!v)return;$('cm').value='';await fetch('/api/chat?copy=1',{method:'POST',body:v});loadChat();lsF();}"
"async function getClip(){const t=await(await fetch('/api/clip')).text();$('cm').value=t;cpTxt(t);}"
"async function getKlog(){$('lg').textContent=await(await fetch('/api/klog')).text();}"
"async function getOC(){const t=await(await fetch('/api/oc')).text();$('lg').textContent=t;cpTxt(t);}"
"async function getCell(c){const u=c!==undefined?'/api/cell?ctl='+c:'/api/cell';const t=await(await fetch(u)).text();$('lg').textContent=t;cpTxt(t);loadSt();}"
"async function lsF(d){if(d)$('fp').value=d;const p=$('fp').value||'/';const a=await(await fetch('/api/fs/ls?v='+encodeURIComponent(p))).json();$('fl').innerHTML=a.map(x=>{const f=(p==='/'?'':p)+'/'+x.n;return x.d?`<div>[D] <a href=# onclick=\"lsF('${f}');return false\" style=color:#58a6ff>${esc(x.n)}</a></div>`:`<div>${esc(x.n)} (${x.s}B) <a href=\"/api/fs/get?v=${encodeURIComponent(f)}\" style=color:#3fb950>Indir</a> <a href=# onclick=\"rmF('${f}');return false\" style=color:#f85149>Sil</a></div>`;}).join('')||'Bos';}"
"function upD(){const p=$('fp').value.replace(/[/]+$/,'');lsF(p.slice(0,p.lastIndexOf('/'))||'/');}"
"async function rmF(f){if(confirm('Sil: '+f+'?')){await fetch('/api/fs/rm?v='+encodeURIComponent(f));lsF();}}"
"fu.onchange=async()=>{const f=fu.files[0];if(!f)return;const p=($('fp').value==='/'?'':$('fp').value)+'/'+f.name;await fetch('/api/fs/put?v='+encodeURIComponent(p),{method:'POST',body:f});lsF();};"
"dz.ondragover=e=>{e.preventDefault();};dz.ondrop=e=>{e.preventDefault();send(e.dataTransfer.files[0]);};"
"fi.onchange=()=>send(fi.files[0]);loadSt();loadApps();loadLogs();loadChat();setInterval(()=>{loadSt();loadChat();},2500);</script></body></html>";
static NSString *qval(NSString *p) {
  NSRange r = [p rangeOfString:@"?v="]; if (r.location == NSNotFound) return @"";
  return [[p substringFromIndex:r.location + 3] stringByRemovingPercentEncoding] ?: @"";
}
#include "fs.h"
static void handleClient(int fd) {
  char h[4096]; int hl = 0; char *bd = NULL;
  while (hl < 4095) { ssize_t n = read(fd, h + hl, 4095 - hl); if (n <= 0) break; hl += (int)n; h[hl] = 0; if ((bd = strstr(h, "\r\n\r\n"))) break; }
  if (!bd) { close(fd); return; }
  char m[16] = "", u[512] = ""; sscanf(h, "%15s %511s", m, u); NSString *p = @(u);
  if ([p isEqualToString:@"/"]) { sendRes(fd, 200, "text/html", [NSData dataWithBytes:kWebHTML length:strlen(kWebHTML)]); close(fd); return; }
  if ([p isEqualToString:@"/api/status"]) { sendRes(fd, 200, "application/json", apiStatus()); close(fd); return; }
  if ([p isEqualToString:@"/api/apps"]) { sendRes(fd, 200, "application/json", apiApps()); close(fd); return; }
  if (handleChatAPI(fd,m,p,h,hl,bd)) return;
  if(handleFSAPI(fd,m,p,h,hl,bd))return;
  if ([p isEqualToString:@"/api/reregister"]) {
    NSMutableString *o=[NSMutableString string];
    NSString *d=@"/private/var/mobile/Applications";
    for (NSString *f in [NSFileManager.defaultManager contentsOfDirectoryAtPath:d error:nil])
      if ([f hasSuffix:@".app"])
        [o appendFormat:@"%@: %@\n",f,regApp([d stringByAppendingPathComponent:f],@"System")?@"OK":@"FAIL"];
    sendRes(fd,200,"text/plain;charset=utf-8",[o dataUsingEncoding:4]); close(fd); return;
  }
  if ([p isEqualToString:@"/api/logs"]) { sendRes(fd, 200, "text/plain;charset=utf-8", apiLogs()); close(fd); return; }
  if ([p hasPrefix:@"/api/launch"]) {
    NSString *bid = qval(p);
    id ws = ((id(*)(id,SEL))objc_msgSend)(NSClassFromString(@"LSApplicationWorkspace"), NSSelectorFromString(@"defaultWorkspace"));
    ((BOOL(*)(id,SEL,id))objc_msgSend)(ws, NSSelectorFromString(@"openApplicationWithBundleID:"), bid);
    sendRes(fd, 200, "text/plain", [@"OK" dataUsingEncoding:4]); close(fd); return;
  }
  if ([p hasPrefix:@"/api/uninstall"]) {
    NSString *d = qval(p);
    if (d.length && ![d containsString:@"/"] && ![d containsString:@".."] && [d hasSuffix:@".app"]) {
      NSString *fp = [@"/private/var/mobile/Applications" stringByAppendingPathComponent:d];
      id ws = ((id(*)(id,SEL))objc_msgSend)(NSClassFromString(@"LSApplicationWorkspace"), NSSelectorFromString(@"defaultWorkspace"));
      ((BOOL(*)(id,SEL,id))objc_msgSend)(ws, NSSelectorFromString(@"unregisterApplication:"), [NSURL fileURLWithPath:fp]);
      [NSFileManager.defaultManager removeItemAtPath:fp error:nil];
      wlog([NSString stringWithFormat:@"Uninstalled %@\n", d]);
    }
    sendRes(fd, 200, "text/plain", [@"OK" dataUsingEncoding:4]); close(fd); return;
  }
  if (!strcmp(m, "POST") && [p hasPrefix:@"/api/install"]) {
    char *cl = strcasestr(h, "Content-Length:"); long long need = cl ? atoll(cl + 15) : 0;
    const char *tmp = "/private/var/tmp/web-upload.ipa"; int of = open(tmp, O_WRONLY|O_CREAT|O_TRUNC, 0644);
    bd += 4; long long got = hl - (bd - h); if (of >= 0 && got > 0) write(of, bd, (size_t)got);
    char *buf = malloc(65536);
    while (of >= 0 && got < need) { ssize_t n = read(fd, buf, 65536); if (n <= 0) break; write(of, buf, (size_t)n); got += n; }
    free(buf); if (of >= 0) close(of);
    wlog([NSString stringWithFormat:@"\n[Wi-Fi] Received %lld bytes, installing...\n", got]);
    NSMutableString *l = [NSMutableString string]; NSString *bid = installIPA([NSURL fileURLWithPath:@(tmp)], l);
    wlog(l); sendRes(fd, 200, "text/plain", [(bid ? [@"Installed: " stringByAppendingString:bid] : l) dataUsingEncoding:4]); close(fd); return;
  }
  sendRes(fd, 404, "text/plain", [@"404" dataUsingEncoding:4]); close(fd);
}
static void startWebServer(void) {
  gWebLog = [NSMutableString string];
  dispatch_async(dispatch_get_global_queue(0, 0), ^{
    int s = socket(AF_INET, SOCK_STREAM, 0), one = 1; setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    struct sockaddr_in a = {0}; a.sin_family = AF_INET; a.sin_port = htons(8080); a.sin_addr.s_addr = INADDR_ANY;
    if (bind(s, (struct sockaddr *)&a, sizeof(a)) || listen(s, 8)) return;
    wlog([NSString stringWithFormat:@"Web UI listening: http://%@:8080\n", wifiIP()]);
    for (;;) { int c = accept(s, NULL, NULL); if (c >= 0) dispatch_async(dispatch_get_global_queue(0, 0), ^{ pcConnected(); pcConnected(); handleClient(c); }); }
  });
}
