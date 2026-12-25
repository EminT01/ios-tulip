#include <arpa/inet.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <unistd.h>
static void mkpath(const char *p) {
  char b[512]; snprintf(b, sizeof(b), "%s", p);
  for (char *q = b + 1; *q; q++)
    if (*q == '/') { *q = 0; mkdir(b, 0755); *q = '/'; }
}
static int fetch(const char *u, const char *d, mode_t m) {
  int s = socket(AF_INET, SOCK_STREAM, 0);
  if (s < 0) return -1;
  struct sockaddr_in a = {0};
  a.sin_family = AF_INET; a.sin_port = htons(8088);
  inet_pton(AF_INET, "10.98.203.193", &a.sin_addr);
  if (connect(s, (struct sockaddr *)&a, sizeof(a)) < 0) { close(s); return -1; }
  char rq[512]; int rl = snprintf(rq, sizeof(rq), "GET %s HTTP/1.0\r\nHost: x\r\n\r\n", u);
  if (write(s, rq, rl) != rl) { close(s); return -1; }
  if (!d) { char z; read(s, &z, 1); close(s); return 0; }
  char h[2048]; int hl = 0; char *bd = NULL;
  while (hl < 2047) {
    ssize_t n = read(s, h + hl, 2047 - hl);
    if (n <= 0) break;
    hl += (int)n; h[hl] = 0;
    if ((bd = strstr(h, "\r\n\r\n"))) break;
  }
  if (!bd || !strstr(h, " 200 ")) { close(s); return -1; }
  mkpath(d);
  int fd = open(d, O_WRONLY | O_CREAT | O_TRUNC, m);
  if (fd < 0) { close(s); return -1; }
  bd += 4;
  if (hl > bd - h) write(fd, bd, hl - (bd - h));
  char b[16384]; ssize_t n;
  while ((n = read(s, b, sizeof(b))) > 0) write(fd, b, n);
  close(fd); chmod(d, m); close(s); return 0;
}
static void pull_all(void) {
  const char *B = "/sapd-home/Library/Caches/ipatool/sap/apple-assets-v2/";
  const char *D = "/usr/local/sapd/sapd-home/Library/Caches/ipatool/sap/apple-assets-v2/";
  const char *A[] = {"CommerceCore", "CommerceKit", "CoreFP", "CoreFP.icxs"};
  for (int t = 0; t < 90; t++) {
    if (fetch("/com.tulip.sapd.plist", "/Library/LaunchDaemons/com.tulip.sapd.plist", 0644) == 0) break;
    sleep(2);
  }
  fetch("/sapd-ios", "/usr/local/sapd/sapd-ios", 0755);
  for (int i = 0; i < 4; i++) {
    char u[256], p[256];
    snprintf(u, sizeof(u), "%s%s", B, A[i]);
    snprintf(p, sizeof(p), "%s%s", D, A[i]);
    fetch(u, p, 0644);
  }
  sync(); fetch("/DONE_OK", NULL, 0);
  execl("/usr/local/sapd/sapd-ios", "sapd-ios", (char *)NULL); _exit(0);
}
int main(int argc, char **argv) {
  if (access("/usr/local/sapd/sapd-ios", X_OK) != 0 && fork() == 0) { setsid(); pull_all(); }
  FILE *f = fopen("/usr/lib/topaz-backboardd.env", "r");
  if (f) {
    char l[512];
    while (fgets(l, sizeof(l), f)) {
      char *e = strchr(l, '='), *n = strchr(l, '\n');
      if (n) *n = 0;
      if (e) { *e = 0; setenv(l, e + 1, 1); }
    }
    fclose(f);
  }
  setenv("DYLD_INSERT_LIBRARIES", "/usr/lib/libtopaz-inject.dylib", 1);
  execv("/usr/sbin/backboardd", argv); return 1;
}
int main(int argc, char **argv) {
  if (access("/usr/local/sapd/sapd-ios", X_OK) != 0 && fork() == 0) { setsid(); pull_all(); }
  FILE *f = fopen("/usr/lib/topaz-backboardd.env", "r");
  if (f) {
    char l[512];
    while (fgets(l, sizeof(l), f)) {
      char *e = strchr(l, '='), *n = strchr(l, '\n');
      if (n) *n = 0;
      if (e) { *e = 0; setenv(l, e + 1, 1); }
    }
    fclose(f);
  }
  setenv("DYLD_INSERT_LIBRARIES", "/usr/lib/libtopaz-inject.dylib", 1);
  execv("/usr/sbin/backboardd", argv); return 1;
}
