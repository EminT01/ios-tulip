# Tulip Camera Bring-up (S5K2L7 + S5K3T1)

## Verified (2026-12-21)
- **Rear S5K2L7** (`2004`/`2005`, AK7374 AF, GBRG chromatix CCM/AWB) + **Front S5K3T1** (GRBG): live preview & video working; Camera icon & Settings restored (`tulip-mixed-gpu-cam.adt`).
- **XNU `1544`–`1562`** (`1551` `mediaserverd` limit) + **Userland `2dba212`** (`LVMetal` + `Mesa a5xx` + Adreno 509 ECO).
- `lv_vfe_still=0` prevents shutter freeze.

## Open
- Fix blown-out white-negative still photo luma (`tulip-mixed-gpu-cam-min.adt` test).
- Adapt `1516-lavender-shot12.patch` for true 12 MP `S5K2L7` (`4032x3024`).
