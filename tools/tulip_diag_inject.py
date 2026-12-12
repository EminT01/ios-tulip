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

# 2. SweetPlatformExpert.cpp: IORTC yayinla (30 sn acilis beklemesini kaldir)
p = Path("iokit/Kernel/arm/SweetPlatformExpert.cpp")
s = p.read_text()
old_pe = "\tregisterService();\n"
new_pe = '\tregisterService();\n\tpublishResource("IORTC");\n'
assert old_pe in s, "SweetPlatformExpert registerService not found"
p.write_text(s.replace(old_pe, new_pe, 1))

# 3. SweetHID.cpp: 2280 panel boyu, tulipfb_top=N, sweetvolhome=1
p = Path("iokit/Kernel/arm/hid/SweetHID.cpp")
s = p.read_text()

old_y1 = "y = y < 0 ? 0 : (y > 2339 ? 2339 : y);         /* lavender panel: 2340 rows */"
new_y1 = "y = y < 0 ? 0 : (y > 2279 ? 2279 : y);         /* tulip panel: 2280 rows */"
assert old_y1 in s, "SweetHID y clamp not found"
s = s.replace(old_y1, new_y1, 1)

old_y2 = "y < SWEET_TOUCH_EDGE_PX || y > 2339 - SWEET_TOUCH_EDGE_PX;"
new_y2 = "y < SWEET_TOUCH_EDGE_PX || y > 2279 - SWEET_TOUCH_EDGE_PX;"
assert old_y2 in s, "SweetHID edge not found"
s = s.replace(old_y2, new_y2, 1)

old_ny = "\tIOFixed ny = fit ? (IOFixed)(((int64_t)y << 16) / 2340) : (IOFixed)(((int64_t)(y + fOffY) << 16) / fLogicalH);"
new_ny = """\tstatic int fb_top = -1;
\tif (fb_top < 0) {
\t\tfb_top = 0;
\t\tPE_parse_boot_argn("tulipfb_top", &fb_top, sizeof(fb_top));
\t\tif (fb_top < 0 || fb_top > 400) fb_top = 0;
\t}
\tint eff_y = y - fb_top;
\tint eff_h = 2280 - fb_top;
\tif (eff_y < 0) eff_y = 0;
\tif (eff_y >= eff_h) eff_y = eff_h - 1;
\tIOFixed ny = fit ? (IOFixed)(((int64_t)eff_y << 16) / eff_h) : (IOFixed)(((int64_t)(y + fOffY) << 16) / fLogicalH);"""
assert old_ny in s, "SweetHID ny not found"
s = s.replace(old_ny, new_ny, 1)

old_key = "\tif (gSweetButtons && key >= 0 && key < (int)(sizeof(usages) / sizeof(usages[0]))) {"
new_key = """\tstatic int volhome = -1;
\tif (volhome < 0) {
\t\tint v = 0;
\t\tvolhome = (PE_parse_boot_argn("sweetvolhome", &v, sizeof(v)) && v) ? 1 : 0;
\t}
\tif (volhome && key == 2) {
\t\tkey = 3;
\t}
\tif (gSweetButtons && key >= 0 && key < (int)(sizeof(usages) / sizeof(usages[0]))) {"""
assert old_key in s, "SweetHID sweet_hid_key not found"
s = s.replace(old_key, new_key, 1)
p.write_text(s)

# 4. SweetFramebuffer.cpp: tulipfb_top=N (centik alti bosluk + ust serit siyah)
p = Path("iokit/Kernel/arm/SweetFramebuffer.cpp")
s = p.read_text()
old_fb = "\tif (pw > 2048 || lw == 0 || pw == 0 || ph == 0) {"
new_fb = """\tstatic int fb_top = -1;
\tif (fb_top < 0) {
\t\tfb_top = 0;
\t\tPE_parse_boot_argn("tulipfb_top", &fb_top, sizeof(fb_top));
\t\tif (fb_top < 0 || fb_top > 400) fb_top = 0;
\t}
\tif (fb_top > 0 && (uint32_t)fb_top < ph) {
\t\tstatic bool cleared_top;
\t\tif (!cleared_top) {
\t\t\tbzero(dst, (size_t)fb_top * dstRowBytes);
\t\t\tcleared_top = true;
\t\t}
\t\tdst += (uint64_t)fb_top * dstRowBytes;
\t\tph -= (uint32_t)fb_top;
\t}
\tif (pw > 2048 || lw == 0 || pw == 0 || ph == 0) {"""
assert old_fb in s, "SweetFramebuffer sweet_fit_copy not found"
p.write_text(s.replace(old_fb, new_fb, 1))

print("[+] tulip_diag_inject.py: all 4 tulip hardware patches applied")
