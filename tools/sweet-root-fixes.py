#!/usr/bin/env python3
"""Mount edilmis iOS root imajina tulip duzeltmelerini uygular (tekrar calistirmak guvenli).

Kullanim (root olarak, imaj /root/lv-work/mnt'a bagliyken):
    python3 sweet-root-fixes.py /root/lv-work/mnt

1) CoreImage: +[CIContext(Internal) internalContextWithEAGLContext:options:] girisini "mov x0,xzr; ret"
   yapar. GPU/GL yokken CI::GLContext::init NULL fonksiyon cagirip Ayarlar'i (Erisilebilirlik, Ses)
   cokertiyordu. Yamadan once dosyadaki baytlari dogrular, uymazsa dokunmaz.
2) ScreenTimeAgent: .../Application Support/com.apple.remotemanagementd klasoru yoksa olusturur
   (sahip/izinler 'Application Support'tan kopyalanir).
"""
import os, sys, shutil

ORIG = bytes.fromhex("ff4304d1e9230a6d")      # sub sp,sp,#0x110 ; stp d9,d8,[sp,#0xa0]
PATCH = bytes.fromhex("000080d2c0035fd6")  # mov x0,xzr ; ret
CACHE = "System/Library/Caches/com.apple.dyld/dyld_shared_cache_arm64.07"
OFFSET = 0xa1640

def coreimage(root):
    p = os.path.join(root, CACHE)
    if not os.path.isfile(p):
        print("CoreImage: %s yok, atlandi" % CACHE); return
    with open(p, "r+b") as f:
        f.seek(OFFSET); cur = f.read(8)
        if cur == PATCH:
            print("CoreImage: zaten yamali"); return
        if cur != ORIG:
            print("CoreImage: UYUSMUYOR (%s), dokunmadim" % cur.hex()); return
        bak = p + ".orig"
        if not os.path.exists(bak):
            shutil.copyfile(p, bak)
            print("CoreImage: yedek %s" % bak)
        f.seek(OFFSET); f.write(PATCH); f.flush(); os.fsync(f.fileno())
    print("CoreImage: yamalandi")

def remotemanagement(root):
    parent = os.path.join(root, "private/var/mobile/Library/Application Support")
    d = os.path.join(parent, "com.apple.remotemanagementd")
    if not os.path.isdir(parent):
        print("remotemanagementd: 'Application Support' yok, atlandi"); return
    if os.path.isdir(d):
        print("remotemanagementd: klasor zaten var"); return
    st = os.stat(parent)
    os.mkdir(d)
    os.chown(d, st.st_uid, st.st_gid)
    os.chmod(d, st.st_mode & 0o7777)
    print("remotemanagementd: olusturuldu (uid %d gid %d mode %o)" % (st.st_uid, st.st_gid, st.st_mode & 0o7777))

if __name__ == "__main__":
    if len(sys.argv) != 2 or not os.path.isdir(sys.argv[1]):
        sys.exit(__doc__)
    coreimage(sys.argv[1]); remotemanagement(sys.argv[1])
