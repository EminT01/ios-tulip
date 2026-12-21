# Tulip Camera Bring-up (S5K2L7 + S5K3T1)

<!-- STATUS-2026-12-21-START -->
> **Güncel Proje Durumu (2026-12-21 — Aktif dal: `tulip-16k-mixed`)**
> - **Çalışanlar (Canlı Doğrulandı):** iOS 16.7.16 (`20H392`, D22AP) 16K Gold + 4K Silver (`TOPAZ_MIXED`); XTRM CPU OC Gold **2.457 GHz** (`2008`, `L=128`) + Silver **2.016 GHz** (`2009`, `L=96/105`); Adreno 509 GPU + A509 ECO fix (`c440c7f`, `430 MHz`, `2dba212` `LVMetal`/Mesa); **Arka (`S5K2L7`) + Ön (`S5K3T1`) Kamera video & fotoğraf çekim/kayıt** (`LVMC0003` boş cache ile beyaz-negatif çözüldü); WCN3990 Wi-Fi; TAS2557 Ses (`audio_ios=1`); Ekran 60Hz + Backlight; Safari; Haptics; Temiz journaled HFS+ (`2007`, `22747 MiB`); Saat UTC+3 `Europe/Istanbul` (`2010` v2).
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

## Verified (2026-12-21)
- **Rear S5K2L7** (`2004`/`2005`, AK7374 AF, GBRG chromatix CCM/AWB) + **Front S5K3T1** (GRBG): live preview, **video AND still photos** working with normal colors and saving to Gallery (`tulip-mixed-gpu-cam.adt`, `lv_vfe_still=0`).
- **Still Photo Fix:** 24 B empty `LVMC0003` `LVMetal.cache` fixes blown-out white-negative luma from stale NRF shaders.
- **XNU `1544`, `1546`–`1548`, `1551`, `1556`, `1558`, `1561`, `1562`** (`1545-mixslots` dropped) + **Userland `2dba212`** (A509 ECO).

## Open
- Adapt `1516-lavender-shot12.patch` for true 12 MP `S5K2L7` (`4032x3024`).
