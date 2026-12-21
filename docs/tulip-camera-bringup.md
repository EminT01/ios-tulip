# Tulip Camera Bring-up (S5K2L7 + S5K3T1)

> Güncel proje durumu: [README → Status](../README.md#status)

## Verified (2026-12-21)
- **Rear S5K2L7** (`2004`/`2005`, AK7374 AF, GBRG chromatix CCM/AWB) + **Front S5K3T1** (GRBG): live preview, **video AND still photos** working with normal colors and saving to Gallery (`tulip-mixed-gpu-cam.adt`, `lv_vfe_still=0`).
- **Still Photo Fix:** 24 B empty `LVMC0003` `LVMetal.cache` fixes blown-out white-negative luma from stale NRF shaders.
- **XNU `1544`, `1546`–`1548`, `1551`, `1556`, `1558`, `1561`, `1562`** (`1545-mixslots` dropped) + **Userland `2dba212`** (A509 ECO).

## Open
- Adapt `1516-lavender-shot12.patch` for true 12 MP `S5K2L7` (`4032x3024`).
