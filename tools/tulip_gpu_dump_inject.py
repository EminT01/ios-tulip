#!/usr/bin/env python3
"""GPU OC teshis dokumu (salt-okunur): msm_gfx_ldo / CPR4 / mem-acc / GDSC / gpucc.

tulip_diag_inject.py'den calistirilir (patch'ler uygulandiktan sonra, kaynak agacinin icinde).
Hicbir baglam bulunamazsa UYARI verir ve o parcayi atlar; derlemeyi BOZMAZ.

Acma:   lv_gpu_diag=1  -> LDO(13 kelime) + mem-acc + GDSC + gpucc + bin
        lv_gpu_diag=2  -> yukarisi + CPR4 (0x05061000, ilk 16 kelime)  [okuma hang riski var]
        sysctl kern.tulip.gpu_dump=1  -> canli dokum (seviye 2), cikti kernel log'una (LVDIAG)
Log:    grep LVDIAG
"""
from pathlib import Path

DUMP_FN = r'''
void lvdiag_dump(const char *tag, int force)
{
	uint32_t lvl = (uint32_t)force;
	static volatile uint32_t *ldo, *cpr, *ma, *fu;
	if (lvl == 0) {
		(void)PE_parse_boot_argn("lv_gpu_diag", &lvl, sizeof(lvl));
	}
	if (lvl == 0) {
		return;
	}
	if (!ldo) ldo = (volatile uint32_t *)ml_io_map(0x0506e000, 0x1000);
	if (!ma) ma = (volatile uint32_t *)ml_io_map(0x01fcf000, 0x1000);
	if (!fu) fu = (volatile uint32_t *)ml_io_map(0x00784000, 0x1000);
	LOG("LVDIAG %s: cx %u mV bin %#x memacc %#x %#x", tag, (uint32_t)lv_cx_mv(),
	    fu ? ((fu[0x1a0 / 4] >> 21) & 0xffu) : 0u, ma ? ma[0] : 0u, ma ? ma[1] : 0u);
	if (lv_gpucc) {
		LOG("LVDIAG %s: gdsc cx %#x gx %#x rcg cmd %#x cfg %#x", tag,
		    lv_r(lv_gpucc, 0x1004), lv_r(lv_gpucc, 0x1094), lv_r(lv_gpucc, 0x1070), lv_r(lv_gpucc, 0x1074));
	}
	if (ldo) {
		LOG("LVDIAG %s: ldo[0..6] %08x %08x %08x %08x %08x %08x %08x", tag,
		    ldo[0], ldo[1], ldo[2], ldo[3], ldo[4], ldo[5], ldo[6]);
		LOG("LVDIAG %s: ldo[7..12] %08x %08x %08x %08x %08x %08x", tag,
		    ldo[7], ldo[8], ldo[9], ldo[10], ldo[11], ldo[12]);
	}
	if (lvl >= 2) {
		if (!cpr) cpr = (volatile uint32_t *)ml_io_map(0x05061000, 0x1000);
		if (cpr) {
			LOG("LVDIAG %s: cpr4[0..7] %08x %08x %08x %08x %08x %08x %08x %08x", tag,
			    cpr[0], cpr[1], cpr[2], cpr[3], cpr[4], cpr[5], cpr[6], cpr[7]);
			LOG("LVDIAG %s: cpr4[8..15] %08x %08x %08x %08x %08x %08x %08x %08x", tag,
			    cpr[8], cpr[9], cpr[10], cpr[11], cpr[12], cpr[13], cpr[14], cpr[15]);
		}
	}
}
extern "C" void tulip_gpu_dump_c(void) { lvdiag_dump("sysctl", 2); }

'''

SYSCTL = r'''
extern void tulip_gpu_dump_c(void);
static int tulip_sysctl_gpu_dump SYSCTL_HANDLER_ARGS {
	int v = 0, e = SYSCTL_OUT(req, &v, sizeof(v));
	if (e || !req->newptr) return e;
	e = SYSCTL_IN(req, &v, sizeof(v));
	if (e) return e;
	tulip_gpu_dump_c();
	return 0;
}
SYSCTL_PROC(_kern_tulip, OID_AUTO, gpu_dump, CTLTYPE_INT | CTLFLAG_RW | CTLFLAG_ANYBODY | CTLFLAG_LOCKED, 0, 0, tulip_sysctl_gpu_dump, "I", "");

'''

DECL = "void lvdiag_dump(const char *, int);"


def edit(path, steps):
    p = Path(path)
    if not p.exists():
        print(f"WARNING tulip_gpu_dump_inject: {path} yok, atlandi")
        return False
    s = p.read_text()
    ok = True
    for name, old, new in steps:
        if s.count(old) != 1:
            print(f"WARNING tulip_gpu_dump_inject: {path}: '{name}' baglami {s.count(old)} kez bulundu (1 olmali), atlandi")
            ok = False
            continue
        s = s.replace(old, new, 1)
    p.write_text(s)
    return ok


top = "iokit/Kernel/arm/TopazRpm.cpp"
anchor_fn = 'extern "C" void tulip_gpu_diag_read(uint32_t *o) {'
t = Path(top)
have_fn = t.exists() and t.read_text().count(anchor_fn) == 1
if not have_fn:
    print("WARNING tulip_gpu_dump_inject: tulip_gpu_diag_read bulunamadi -> dokum eklenmedi")
else:
    edit(top, [
        ("dump fonksiyonu", anchor_fn, DUMP_FN + anchor_fn),
        ("probe oncesi",
         "\t\tif (mhz == 600 && en && lv && lvl >= 0x180) {",
         "\t\t{ " + DECL + " lvdiag_dump(\"probe-pre\", 0); }\n\t\tif (mhz == 600 && en && lv && lvl >= 0x180) {"),
        ("probe sonrasi",
         '\t\tLOG("LVGPU gfx3d %u MHz: rcg cmd %#x cfg %#x"',
         "\t\t{ " + DECL + " lvdiag_dump(\"probe-post\", 0); }\n" + '\t\tLOG("LVGPU gfx3d %u MHz: rcg cmd %#x cfg %#x"'),
        ("governor PLL",
         "\t\tif (lv_gpu_pll(0, hi)) { lv_gpu_pll_ok = true; pll_cur = hi; }",
         "\t\t{ " + DECL + " lvdiag_dump(\"gov-pre\", 0); }\n"
         "\t\tif (lv_gpu_pll(0, hi)) { lv_gpu_pll_ok = true; pll_cur = hi; { " + DECL + " lvdiag_dump(\"gov-post\", 0); } }"),
    ])
    edit("bsd/dev/redwood_net.c", [
        ("sysctl", "void\nredwood_net_init(void)\n{", SYSCTL + "void\nredwood_net_init(void)\n{"),
    ])
