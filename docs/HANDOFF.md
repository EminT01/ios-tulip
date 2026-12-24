# ios-tulip — Devir Teslim Notu

> Güncel proje durumu: [README → Status](../README.md#status) · Son güncelleme: 2026-12-24

## Proje ve Dallar
Redmi Note 6 Pro (`tulip`, SDM636, Adreno 509, 3 GB RAM) üzerinde yerel **iOS 16.7.16 (`20H392`, iPhone X `D22AP`)**.
- **`main` (aktif dal):** `ios-lavender` tabanlı 16K Gold + 4K Silver (`TOPAZ_MIXED=1`, `MACHINE_CONFIG=SWEET`), Adreno 509 GPU, kamera, Bluetooth, Wi-Fi, ses, 3.5 mm jak, haptics.
- **`old-main` (eski 4K `VINCE` — DOKUNULMAZ):** İlk çalışan CPU-render portun hatırası/referansı olarak olduğu gibi bırakıldı.

## Mevcut Durum (`main`)
### Çalışıyor
- **CPU/Pil:** 4× Gold (0.3–2.457 GHz) + 4× Silver (0.3–2.016 GHz); ekran kapalı 8 çekirdek 300 MHz + uV (700/640 mV) + kademeli governor + idle `SIGSTOP` (`2012`–`2014`) → **~90.7 mA** (~44 sa).
- **GPU/Ekran:** Adreno 509 @ 430 MHz (`LVMetal` + Mesa), 60 Hz `@2x` (`828×1792`), WLED, panel sleep/wake, haptics, Safari (`sRGB` ADT, bkz. [SAFARI-BLACK-SCREEN-FIX.md](SAFARI-BLACK-SCREEN-FIX.md)).
- **Kamera/Ses/Bağlantı:** Ön (`S5K3T1`) + arka (`S5K2L7` AF+CCM) + derinlik (`S5K5E8`), karanlık `lumaboost`, Wi-Fi, Bluetooth A2DP (`2015`), TAS2557, 3.5 mm jak (`1277`), `TulipIPA.app` (`2013`), iOS Kapat/Yeniden Başlat (`1609`).

### Açık İşler
1. **Portrait & `LVMetal.cache`:** Derinlik çalışıyor (`lv_cam_tele=1`); Portrait için Adreno 509 shader cache gerek (günlükte 24 B boş `LVMC0003` kullanılır).
2. **S3 Suspend & FairPlay:** Donanımsal S3 yok (~91 mA taban); GPS, USB `lockdownd` ve hücresel arama `fairplayd.H2` / baseband aktivasyonuna takılır.

## Yapı, Günlük `CMDLINE` ve Log
- **XNU (`xnu-tulip-mixed.yml`):** `0001..1609` + `1500..1502`, `2000..2016`. Varsayılanlar `2011`'de gömülü; **boot imajı ≤ 35 MB**, `CMDLINE ≤ 588 B`, çıktı `shim-tulip/out/tulip-boot-16k.img`.
- **Günlük `CMDLINE` (~262 B; log için `sweetlog=1` ekle):**
  `debug=0xc serial=3 keepsyms=1 rd=ufsroot0 ufsrw=1 rootrw=1 wdt=-1 unentitled_ios_sim_launch=1 ignition_level=1 wdt_test=no_user_checkin launchd_unsecure_cache=1 topaz_inject=/usr/lib/libtopaz-inject.dylib,mediaserverd,Preferences,mediaanalysisd,photoanalysisd,TikTok,YouTube`
- **Log (TWRP):** `userdata` son 16 MB (`SWEETLOG` ring; `1602` nedeniyle `sweetlog=1` gerekir).

## 2026-12-19 — Userdata/HFS+ Cozuldu & 1514-1543 Sync
- **Userdata / HFS+ Cozuldu (0 hata):** Journaled `ios16-root-journaled.simg` + `2007-tulip-hfs-safe.patch` (16 MiB log ring rezervi + 15s `TULIP SYNC`) + `lv_hfs_grow=1` -> `iOSRoot 22747 MiB` (~8.5 GB bos, `device 22763 MiB`), `hfs_mark_inconsistent = 0`.
- **Kernel `1514..1543` (`50525660362`):** CPP (`cpp_firmware_v1_12_0.fw`), HDR (`1517`), 10-bit VFE0/AE (`1535`/`1536`), renk (`1542`, `GRBG` korundu, `1523` `cam_lib_name`), kilit fix (`1524`/`1540`), `lv_panel_sleep=1`.
- **Userland (`50526111044`):** Yeni `libOSMesa` (`ul-part1`) + `LVMetal` (`ul-part2`, `lv_tg4_nudge`, 6/6 NRF cache) + `tools/irfix.py` + `BOOT-ARGS.md` (486 arg).

## 2026-12-20 — XTRM CPU OC (2.457 / 2.016 GHz) & Camera
- **Gold 2.457 GHz (`2008`, CI `50548701128`)**: `L=128`, `1028 mV apc acc 3`, `CV_TOP_MV=1080`, `ta_cost[]+=131`. Live verified: `487 s` @ `2457 MHz`, max `68-75°C`, 0 crashes (`LVF downs: 237`).
- **Silver 2.016 GHz (`2009`, CI `50667997451`)**: `L=96/105` (`1843/2016 MHz`), `960/1028 mV`, APM (`+0x04/+0x0c`) + `pwrcl` mem-acc (`0x179d1360/1364`). Live verified: `430 s` @ `2016 MHz 100%`, `1028 mV apc acc 3`, 0 crashes (`LVS downs: 73`).
- **Stability**: `lv_stall=0`, `lv_therm_ios=0`, GPU `lv_gpu_hi=430` (`rec 0/0`), HFS+ clean (`22.7 GB`, 0 corrupt).
- **Camera**: `lv_vfe_still=0` (no shutter freeze), `tulip-mixed-gpu-cam.adt` (`/arm-io/isp` + `/product/camera`) restores Camera icon & Settings; rear+front video OK.

## 2026-12-21 — Timezone (UTC+3), Userland 2dba212 + A509 ECO & XNU 1544-1562
- **Timezone (`2010`, CI `50765149966`):** `sweet_unlink` + `sweet_symlink` ile `/private/var/db/timezone/localtime` -> `/var/db/timezone/zoneinfo/Europe/Istanbul` symlink (UTC+3 canli dogrulandi).
- **Userland (`aa64242`/`c440c7f`, CI `50777572066`):** `ios-lavender` `2dba212` `LVMetal` + `Mesa a5xx` + `freedreno-a5xx-eco.patch` Adreno 509 fix (`ul-part1` `libOSMesa` 35M + `ul-part2` `LVMetal` 21M).
- **XNU (`50778348727`):** `1544`-`1548`, `1551` (`mediaserverd` RAM limiti), `1556`, `1558`, `1561`, `1562`.
- **BOOT-ARGS.md:** `515` arg. **SWEETLOG:** aktif veri `d[4096:4096+hdr[4]]`.
- **Kamera Fotoğraf Çözüldü (2026-12-21):** Eski `spv2ir3` NRF `LVMetal.cache` luma'yı beyaz-negatif yapıyordu; 24 B boş `LVMC0003` cache ile ön+arka fotoğraf ve video normal renkte çekip Galeriye kaydediyor (`lv_vfe_still=0`).
- **XNU Notu:** `1545-lavender-mixslots.patch` (`lv_mix_slots=65536` ile `unnest` donması) çıkarıldı; `1544`, `1546`–`1548`, `1551`, `1556`, `1558`, `1561`, `1562` aktif.

## 2026-12-22 — TulipIPA, Lavender 1563-1571 Sync & UI/Pil Duzeltmeleri
- **TulipIPA (`2013` + `userland/tulip-ipa/`):** `/Applications/TulipIPA.app` eklendi; `bbd_wrap.c` + `LSApplicationWorkspace registerApplicationDictionary:` ile Ana Ekranda dogrulandi.
- **Lavender Sync:** `1563-vbatguard`, `1566-ispblack`, `1571-rdiscan` eklendi; `2011`'e `lv_shot=0` ve `Camera` Metal eklendi.
- **UI & Guc:** `images[2048]` + `patch_tcflush.py` geri yuklendi. Titresim `lv_hap_cfg=1 lv_hap_hold_ms=5 lv_hap_level=500`, standby `lv_sleep=1 lv_sns_lphz=1` (`lv_panel_sleep=3`, `lv_ddr_off_khz=200000`, `lv_gpu_off=3` varsayilan acik).

### 2026-12-22 — Milestone: On-Device IPA Installer (`TulipIPA`)
- `TulipIPA.app` bundled via `2013-tulip-ipa-installer.patch` + `backboardd` auto-register (`LSApplicationWorkspace`).
- Extracts `.ipa` to `/private/var/mobile/Applications/`, strips `embedded.mobileprovision`, registers as `ApplicationType = System`.
- Verified on device: downloaded, installed, and launched `iSH.ipa` cleanly from SpringBoard.

### 2026-12-22 — Milestone: On-Device IPA Installer (`TulipIPA`)
- `TulipIPA.app` via `2013-tulip-ipa-installer.patch` + `backboardd` auto-register (`LSApplicationWorkspace`).
- Extracts to `/private/var/mobile/Applications/`, strips `embedded.mobileprovision`, registers as `System`.
- Verified on device: `iSH.ipa` & TikTok installed and launched from SpringBoard.

### 2026-12-22 — Full Lavender Sync (`e18f2e0`/`ebaa818`) & Migration Fix
- **XNU:** `1545`, `1576`, `1579`, `1582`, `1583`, `1585`, `1586`, `1589`, `1590` synced; `2011` defaults updated (`lv_hap_*`, `lv_sleep=1`, `lv_sns_lphz=1`), `2012` removed (+32 MB GPU VRAM); `2014-tulip-migration-fix` (`tulip_fix_mig=1`) verified to clear Data Migration loop.
- **Userland (`5dde89d`):** Async `LVMetal` (`340K`) + `libOSMesa.8.dylib` (`17M` stripped) verified on device with 24 B empty `LVMetal.cache`.

### 2026-12-22 — Milestone: Bluetooth + A2DP Audio Verified
- **Hardware:** WCN3990 over BLSP2 UART1 at 3.2 Mbit/s (`crbtfw21` + `crnv21` from `bluetooth` partition, real MAC from modem NV 447).
- **Fix:** `tools/tulip-mixed-gpu-cam-bt.adt` (`/arm-io/uart1/bluetooth`) + `2015-tulip-bt-env.patch` (`BT_HCI_TRANSPORT=H4BC:POSIX:com.apple.uart.bluetooth,3000000` injected in `exec_inject_env`, no `launchd.plist` edit).
- **Verified on device:** Settings Bluetooth ON, paired speaker, A2DP music playback works cleanly.
- **Defaults (`2011`):** `bt=1` ve `lv_pool_keep_mb=48` (Video `copy way` önleme) kalıcı varsayılan yapıldı.

### 2026-12-23 — Full Sync (`1591`–`1594`, `lvcamui`), AKS Quiet & Panel Sleep
- **XNU (`51391234617`):** `1591`–`1594`, `2016-tulip-aks-quiet`; `2011` defaults `lv_therm_ios=1`, `lv_panel_sleep=3`. CI: `macos-15-intel` + `--force-bottle`.
- **Userland (`51379475339`):** `LVMetal` (`a4d4293`+`393f777`), `liblv-camui.dylib`, `libOSMesa` (17M), 24 B `LVMetal.cache`.
- **Verified:** 0 panics, 3/3 panel sleep/wake, AKS `0x0` spam gone, GPU pool avg 59.8 MB, camera mode dial OK.

### 2026-12-24 — Dual Rear (`S5K5E8`), `LVMetal` Default & `1581` `camhot`
- **`2011` (`8e81a4a`):** Added `lv_metal_plugin=LVMetal` + `,assetsd` (fixes Photo `mediaserverd` `sig 11`).
- **Dual Rear (`1549`+`1550`–`1572`):** `S5K5E8` `1296x972` @ 30.1 fps + depth map verified (`lv_cam_tele=1`); default `0` (Portrait needs 179 `LVMetal.cache` shaders).
- **`1581` `camhot` (`8e81a4a`):** `tulip` `S5K3T1` `0x2d` + `mclk0`/`mclk1` + `30/60/120` fps.
- **Verified (`boot-cam2-daily.img`, 19M):** Photo, Video, fast rear↔front (`lv_cam_hot=1`) OK; `TikTok,YouTube` in `topaz_inject`.

### 2026-12-24 — Milestone: 3.5 mm Headphone Jack Verified
- **Fix (`1277`, `e2ab22f`):** `jk_poll()` checks `0xF159 & 0x10` switch level + `0xF010 & 0xC0` (`ins_rem_det`/`mbhc_int`).
- **Verified (`boot-jack-test.img`, 19M):** Live plug/unplug switches Speaker ↔ Wired Headphones (`INT0_MI2S_RX` + PM660L HPH).

### 2026-12-24 — Upstream XNU 1598–1605 Sync Verified
- **Synced (`xnu-tulip-mixed` CI `51458322953`, `boot-1605-daily.img`, 19M):** Added upstream `1598-cmdquiet`, `1599-afkeep`, `1600-vfring`, `1601-showdone`, `1602-nodisklog` (default-off disk log protects HFS+ root tail), `1603-shotarm`, `1604-aftap` (always-focus tap), and `1605-vfskip`.
- **Verified on device:** Camera (rear `S5K2L7` CCM + `ak7374` AF, front `S5K3T1`, hot-switch), 3.5 mm jack auto-detect, haptics, and daily smoothness/battery setup (`LVMetal` + `botrim` + `lv_gpu_hi=430`).

### 2026-12-24 — 300 MHz + uV + Gradual Governor (`2012`–`2014`) & Upstream `1606`–`1609`
- **Power/Gov (`2012`–`2014`):** Screen-off cap (`lv_cpu_off_cap=1`), `SIGSTOP` for `aggregated`/`vmd`/`accessoryupdater`/`ReportCrash` (57.1% → 0%), 8-core 300 MHz (`GPLL0/2`, PLLs off) + uV (`700/640 mV`) + gradual governor (`lv_gradual=1`, touch `1747/1401 MHz`).
- **Upstream (`475df28`):** XNU `1606`–`1609` (`afgain`, `darkfadepar`, `snsrail`, `haltrestart`); `libtopaz-gl.dylib` (`packedlazy`, `scanfirst`, `lumaboost`; 24 B `LVMetal.cache` untouched).
- **Verified on battery (`boot-tulip-gov-1609.img`):** Screen-off **`90.7 mA` avg (min `80 mA`, ~44 h)**; Gold 94.6% & Silver 78.5% in 300–1401 MHz; GPU 5.3% (`rec: 0`), 60 Hz, 33–66 °C, 0 panics.
