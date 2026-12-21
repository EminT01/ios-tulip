# Redmi Note 6 Pro (`tulip` / SDM636) — Tüm Donanımlar Uyarlama Referansı

<!-- STATUS-2026-12-21-START -->
> **Güncel Proje Durumu (2026-12-21 — Aktif dal: `tulip-16k-mixed`)**
> - **Çalışanlar (Canlı Doğrulandı):** iOS 16.7.16 (`20H392`, D22AP) 16K Gold + 4K Silver (`TOPAZ_MIXED`); XTRM CPU OC Gold **2.457 GHz** (`2008`, `L=128`) + Silver **2.016 GHz** (`2009`, `L=96/105`); Adreno 509 GPU + A509 ECO fix (`c440c7f`, `430 MHz`, `2dba212` `LVMetal`/Mesa); **Arka (`S5K2L7`) + Ön (`S5K3T1`) Kamera video & fotoğraf çekim/kayıt** (`LVMC0003` boş cache ile beyaz-negatif çözüldü); WCN3990 Wi-Fi; TAS2557 Ses (`audio_ios=1`); Ekran 60Hz + Backlight; Safari; Haptics; Temiz journaled HFS+ (`2007`, `22747 MiB`); Saat UTC+3 `Europe/Istanbul` (`2010` v2).
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

Bu belge, `ios-lavender` (`lavender` / SDM660) içindeki **tüm** donanım alt sistemlerinin `ios-tulip` (`tulip` / SDM636) donanımına nasıl uyarlandığını özetler.

| Alt sistem | `lavender` (SDM660) | `tulip` (SDM636) | Uyarlama Durumu |
|---|---|---|---|
| **CPU (Gold/Silver)** | 4× A73 (2.2 GHz) + 4× A53 | 4× A73 (1.8 GHz) + 4× A53 | `shim-tulip/gold_clock.c` (`L=91`, 1747 MHz) + `1161` (`L_MAX=94`) + `1206–1215` `TOPAZ_MIXED` |
| **GPU (Adreno)** | Adreno 512 (`0x05010200`, GMEM `0x44000`) | Adreno 509 (`0x05000900`, GMEM `0x22000`) | `adapt_lavender_for_tulip.py` ile `1014` güncellendi; `a512_zap` ortak, `LVMetal` + `Mesa` aynı |
| **Ekran & Işık** | `NT36672A` `1080×2340`, WLED | `NT36672A` `1080×2280`, WLED | `1000`, `1021` `2280` satıra çekildi; MDP `0x0c900000`, FB `0x9d400000`, stride `4320` aynı |
| **Dokunmatik** | `NVT-ts` I2C `0x0c175000` (`0x62`) | `NVT-ts` I2C `0x0c175000` (`0x62`) | `1003`, `1010` `2280` satıra çekildi; IRQ GPIO `67`, Reset GPIO `66` birebir aynı |
| **Depolama (eMMC)** | `sdhci-msm-v5` `0x0c0c4000` | `sdhci-msm-v5` `0x0c0c4000` | `1002`, `1289` (`hfs_extendfs`), `1313` (ADMA2) birebir uyumlu |
| **Wi-Fi** | `WCN3990` (`wlanmdsp.mbn`) | `WCN3990` (`wlanmdsp.mbn`) | `1052–1056`, `1300–1309`, `1360–1363` (40 MHz) birebir uyumlu |
| **Bluetooth** | `WCN3990` UART `0x0c1af000` | `WCN3990` UART `0x0c1af000` | `1085–1115`, `1282` birebir uyumlu (A2DP `bluetoothd` çökmesi hariç) |
| **Modem & GPS** | `SDM660` MPSS + `QMI LOC` | `MPSS.AT.3.1-00777-SDM660` | `1038–1079`, `1293–1295`, `1340` ortak platform |
| **Ses (Audio)** | `sdm660sndcard` + `MAX98937` | `sdm660sndcard` + **`TAS2557`** | LPASS/ADSP/APR/kulaklık/ahize/mikrofon (`1274–1281`, `1342`) ortak; `1133-max98937` atlandı, hoparlör amfisi için `TAS2557` I2C tablosu gerekir |
| **Pil & USB** | `PM660` SPMI + `DWC3` (`0x0a800000`) | `PM660` SPMI + `DWC3` (`0x0a800000`) | `1163` (`lv_spmi_lock`), `1168`, `1008` (RPM), `1353` (`usb-mux`) ortak |
| **Video Decode** | Venus (`AppleD5500`) | Venus (`AppleD5500`) | `1322–1331` doğrudan test edilebilir |
| **Sensörler** | HID sensör probu | `BMI120`, `AK09918`, `stk3x1x` | `1290–1292`, `1351` ortak HID katmanı |
