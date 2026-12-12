#!/usr/bin/env python3
from pathlib import Path

# 1. bsd/dev/sweet_usb.c: lv_stall_prepare'i USB EP0 kontrolunden once cagir
p = Path("bsd/dev/sweet_usb.c")
s = p.read_text()
old1 = "static void\nlv_stall_prepare(void)\n{\n\tuint32_t s = 0;"
new1 = "static void\nlv_stall_prepare(void)\n{\n\tuint32_t s = 0;\n\tstatic bool prepped;\n\tif (prepped) return;\n\tprepped = true;"
assert old1 in s, "lv_stall_prepare not found"
s = s.replace(old1, new1, 1)

old2 = '\tPE_parse_boot_argn("lvusb", &enabled, sizeof(enabled));\n\tif (!enabled || started) {\n\t\treturn;\n\t}\n\tstarted = true;'
new2 = old2 + "\n\tlv_stall_prepare();"
assert old2 in s, "sweet_usb_probe not found"
s = s.replace(old2, new2, 1)
p.write_text(s)

# 2. bsd/kern/bsd_init.c: bufferinit sonrasi adim loglari
p = Path("bsd/kern/bsd_init.c")
s = p.read_text()
for target, rep in [
    ('\tbsd_init_kprintf("calling IOKitInitializeTime\\n");\n\tIOKitInitializeTime();', '\tbsd_init_kprintf("calling IOKitInitializeTime\\n");\n\tprintf("TULIP BSD: IOKitInitializeTime\\n");\n\tIOKitInitializeTime();'),
    ('\tbsd_init_kprintf("calling vfsinit\\n");\n\tvfsinit();', '\tbsd_init_kprintf("calling vfsinit\\n");\n\tprintf("TULIP BSD: vfsinit\\n");\n\tvfsinit();'),
    ('\tsweet_hfs_register();', '\tprintf("TULIP BSD: sweet_hfs_register\\n");\n\tsweet_hfs_register();\n\tprintf("TULIP BSD: post-vfsinit\\n");'),
    ('\tbsd_autoconf();', '\tprintf("TULIP BSD: bsd_autoconf\\n");\n\tbsd_autoconf();'),
    ('\t\tbsd_init_kprintf("vfs_mountroot\\n");\n\t\tif (0 == (err = vfs_mountroot())) {', '\t\tbsd_init_kprintf("vfs_mountroot\\n");\n\t\tprintf("TULIP BSD: vfs_mountroot\\n");\n\t\tif (0 == (err = vfs_mountroot())) {'),
]:
    assert target in s, f"missing in bsd_init.c: {target!r}"
    s = s.replace(target, rep, 1)
p.write_text(s)

# 3. iokit/bsddev/IOKitBSDInit.cpp: IOFindBSDRoot giris logu
p = Path("iokit/bsddev/IOKitBSDInit.cpp")
s = p.read_text()
old3 = '\tif (strcmp(rdBootVar, "ufsroot0") == 0) {'
new3 = '\tIOLog("TULIP IOKIT: IOFindBSDRoot rd=%s\\n", rdBootVar);\n' + old3
assert old3 in s, "IOFindBSDRoot ufsroot0 not found"
p.write_text(s.replace(old3, new3, 1))

print("[+] tulip_diag_inject.py: all 3 files patched")
