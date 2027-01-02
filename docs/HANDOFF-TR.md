# ios-tulip — Mühendislik Devir Teslim Notları (TR)

> Güncel durum: [README → Status](../README.md#status) · İngilizce Devir Teslim: [HANDOFF.md](HANDOFF.md) · Türkçe Rehber: [REHBER.md](REHBER.md) · İngilizce Rehber: [GUIDE.md](GUIDE.md) · Son güncelleme: 2026-12-27

## Proje ve Dallar
Xiaomi Redmi Note 6 Pro (`tulip`, Qualcomm SDM636, Adreno 509, 3 GB RAM) üzerinde doğrudan çalışan yerel **iOS 16.7.16 (`20H392`, iPhone X `D22AP`)**.

- **`main` (aktif dal):** `ios-lavender` tabanlı 16K Gold + 4K Silver (`TOPAZ_MIXED=1`, `MACHINE_CONFIG=SWEET`), Adreno 509 GPU, ön/arka/derinlik kameraları, Bluetooth A2DP, Wi-Fi, ses, 3.5 mm kulaklık jakı otomatik algılama, titreşim ve 300 MHz + uV ekran kapalı bekleme.
- **`old-main` (eski 4K `VINCE` — DOKUNULMAZ):** İlk çalışan CPU-render portun hatırası/referansı olarak olduğu gibi bırakıldı.

## Mevcut Durum (`main`)
- **CPU ve Pil:** 4× Gold (16K, 0.3–2.457 GHz) + 4× Silver (4K, 0.3–2.016 GHz); ekran kapalıyken 8 çekirdek 300 MHz (`GPLL0 ÷ 2`, iki CPU PLL'i de kapalı) + Aşama 2 uV (`2018`/`2019`), kademeli governor, yalnızca kernel termali (`lv_therm_ios=0`) ve boşta `SIGSTOP` (`2012`/`2017`) → **`76 mA` bekleme (`sweetlog=1`, günlük ~65–70 mA)** ve **`296.6 mA` (`1.12 W`) ekran açık**.
- **GPU ve Ekran:** Adreno 509 @ 430 MHz (`LVMetal` + Mesa), 60 Hz `@2x` (`828×1792`), WLED parlaklık kontrolü, panel uyku/uyanma, titreşim ve çalışan Safari (`sRGB` ADT; bkz. [SAFARI-BLACK-SCREEN-FIX.md](SAFARI-BLACK-SCREEN-FIX.md)).
- **Kamera, Ses ve Bağlantı:** Ön (`S5K3T1`) + arka (`S5K2L7` AF+CCM) + arka derinlik (`S5K5E8`), karanlık oda `lumaboost`, Wi-Fi, Bluetooth A2DP (`2015`), TAS2557 amplifikatör, 3.5 mm jak otomatik algılama (`1277`), `TulipIPA.app` (`2013`), iOS Kapat / Yeniden Başlat (`1609`).
- **Açık İşler:**
  - Portre modu renderer'ı için Adreno 509 uyumlu `LVMetal.cache` gerekiyor (günlük imajlarda 24 bayt boş `LVMC0003` cache kullanılır).
  - Donanımsal S3 derin uyku yok (mevcut ~81.8 mA ort. / 73 mA min tabanı 8 çekirdek 300 MHz + uV + PLL kapalı ile elde edildi).
  - USB `lockdownd` (port 62078), App Store GET kurulumu (katalog/arama canlı) ve hücresel sesli aramalar `fairplayd.H2` DRM / Apple baseband aktivasyon biletlerine takılıyor.

---

## Kilometre Taşları

### 2026-12-19 — Userdata / HFS+ Çözüldü ve Upstream `1514`–`1543` Senkronu
- **Userdata / HFS+ (0 hata):** Journaled `ios16-root-journaled.simg` + `2007-tulip-hfs-safe.patch` (16 MiB log ring rezervi + 15 sn `TULIP SYNC`) + `lv_hfs_grow=1` → `iOSRoot 22747 MiB` (~8.5 GB boş, `device 22763 MiB`), `hfs_mark_inconsistent = 0`.
- **Çekirdek `1514`–`1543` (`50525660362`):** CPP (`cpp_firmware_v1_12_0.fw`), HDR (`1517`), 10-bit VFE0/AE (`1535`/`1536`), renk matrisi (`1542`, `GRBG` korundu, `1523` `cam_lib_name`), kilit düzeltmeleri (`1524`/`1540`), `lv_panel_sleep=1`.
- **Userland (`50526111044`):** Güncel `libOSMesa` (`ul-part1`) + `LVMetal` (`ul-part2`, `lv_tg4_nudge`, 6/6 NRF cache) + `tools/irfix.py` + `BOOT-ARGS.md` (486 argüman).

### 2026-12-20 — XTRM CPU Overclock (2.457 / 2.016 GHz) ve Kamera
- **Gold 2.457 GHz (`2008`, CI `50548701128`):** `L=128`, `1028 mV apc acc 3`, `CV_TOP_MV=1080`, `ta_cost[]+=131`. Cihazda doğrulandı: `487 sn` @ `2457 MHz`, maks `68–75 °C`, 0 çökme (`LVF downs: 237`).
- **Silver 2.016 GHz (`2009`, CI `50667997451`):** `L=96/105` (`1843/2016 MHz`), `960/1028 mV`, APM (`+0x04/+0x0c`) + `pwrcl` mem-acc (`0x179d1360/1364`). Cihazda doğrulandı: `430 sn` @ `2016 MHz 100%`, `1028 mV apc acc 3`, 0 çökme (`LVS downs: 73`).
- **Kararlılık:** `lv_stall=0`, `lv_therm_ios=0`, GPU `lv_gpu_hi=430` (`rec 0/0`), HFS+ temiz (`22.7 GB`, 0 bozulma).
- **Kamera:** `lv_vfe_still=0` (deklanşör donmasını önler), `tulip-mixed-gpu-cam.adt` (`/arm-io/isp` + `/product/camera`) Kamera simgesini ve Ayarlar'ı geri getirdi; arka + ön video doğrulandı.

### 2026-12-21 — Saat Dilimi (UTC+3), Userland `2dba212` + A509 ECO ve XNU `1544`–`1562`
- **Saat Dilimi (`2010`, CI `50765149966`):** `sweet_unlink` + `sweet_symlink` ile `/private/var/db/timezone/localtime` → `/var/db/timezone/zoneinfo/Europe/Istanbul` (UTC+3 cihazda doğrulandı).
- **Userland (`aa64242`/`c440c7f`, CI `50777572066`):** `ios-lavender` `2dba212` `LVMetal` + `Mesa a5xx` + `freedreno-a5xx-eco.patch` Adreno 509 düzeltmesi (`ul-part1` `libOSMesa` 35M + `ul-part2` `LVMetal` 21M).
- **XNU (`50778348727`):** `1544`, `1546`–`1548`, `1551` (`mediaserverd` RAM limiti), `1556`, `1558`, `1561`, `1562` (`1545-lavender-mixslots` ilk başta `unnest` donması nedeniyle çıkarıldı, 2026-12-22'de tekrar senkronlandı).
- **Kamera Fotoğraf Rengi Çözüldü:** Eski `spv2ir3` NRF `LVMetal.cache` luma'yı beyaz-negatif yapıyordu; 24 bayt boş `LVMC0003` cache'e geçilince ön + arka fotoğraf ve video normal renkte çekilip Fotoğraflar'a kaydedildi (`lv_vfe_still=0`).
- **Doküman ve Log:** `BOOT-ARGS.md` (515 argüman); `SWEETLOG` aktif verisi `d[off+4096 : off+4096+wpos]`.

### 2026-12-22 — `TulipIPA.app`, Lavender `1563`–`1590` Senkronu ve Migration Düzeltmesi
- **Cihaz İçi IPA Kurucu (`2013-tulip-ipa-installer.patch` + `userland/tulip-ipa/`):** `/Applications/TulipIPA.app` eklendi ve `backboardd` otomatik kaydı (`LSApplicationWorkspace registerApplicationDictionary:`) yapıldı. Şifresiz `.ipa` dosyalarını `/private/var/mobile/Applications/` içine açar, `embedded.mobileprovision`'ı temizler, `System` olarak kaydeder. `iSH.ipa` ve TikTok ile cihazda doğrulandı.
- **Arayüz ve Güç (`1563`–`1571`):** `images[2048]` + `patch_tcflush.py` geri yüklendi; `1563-vbatguard`, `1566-ispblack`, `1571-rdiscan` eklendi; titreşim (`lv_hap_cfg=1 lv_hap_hold_ms=5 lv_hap_level=500`) ve bekleme varsayılanları (`lv_sleep=1`, `lv_sns_lphz=1`, `lv_panel_sleep=3`, `lv_ddr_off_khz=200000`, `lv_gpu_off=3`) açıldı.
- **Tam Senkron (`e18f2e0`/`ebaa818`) ve Migration Fix:** `1545`, `1576`, `1579`, `1582`, `1583`, `1585`, `1586`, `1589`, `1590` senkronlandı; eski VRAM sınırlayan `2012` kaldırıldı (+32 MB GPU VRAM); `2014-tulip-migration-fix` (`tulip_fix_mig=1`) Veri Aktarımı (Data Migration) döngüsünü temizledi.
- **Userland (`5dde89d`):** Asenkron `LVMetal` (`340K`) + stripped `libOSMesa.8.dylib` (`17M`) 24 B boş `LVMetal.cache` ile doğrulandı.

### 2026-12-22 — Kilometre Taşı: Bluetooth + A2DP Ses Doğrulandı
- **Donanım:** BLSP2 UART1 üzerinden 3.2 Mbit/s hızında WCN3990 (`bluetooth` bölümünden `crbtfw21` + `crnv21`, modem NV 447'den gerçek MAC adresi).
- **Düzeltme:** `tools/tulip-mixed-gpu-cam-bt.adt` (`/arm-io/uart1/bluetooth`) + `2015-tulip-bt-env.patch` (`BT_HCI_TRANSPORT=H4BC:POSIX:com.apple.uart.bluetooth,3000000` `exec_inject_env` ile enjekte edilir, `launchd.plist` değiştirilmez).
- **Cihazda doğrulandı:** Ayarlar'dan Bluetooth açma, hoparlör eşleştirme ve A2DP müzik çalma sorunsuz çalışıyor.
- **Varsayılanlar (`2011`):** `bt=1` ve `lv_pool_keep_mb=48` (video `copy way` düşüşünü önler) kalıcı çekirdek varsayılanı yapıldı.

### 2026-12-23 — Tam Senkron (`1591`–`1594`, `lvcamui`), AKS Sessizleştirme ve Panel Uykusu
- **XNU (`51391234617`):** `1591`–`1594`, `2016-tulip-aks-quiet`; `2011` varsayılanlarına `lv_therm_ios=1`, `lv_panel_sleep=3` eklendi. CI `macos-15-intel` + `--force-bottle` olarak güncellendi.
- **Userland (`51379475339`):** `LVMetal` (`a4d4293`+`393f777`), `liblv-camui.dylib`, `libOSMesa` (17M), 24 B `LVMetal.cache`.
- **Doğrulandı:** 0 panic, 3/3 panel uyku/uyanma, AKS `0x0` log spam'i bitti, GPU havuzu ort. 59.8 MB, kamera mod kadranı çalışıyor.

### 2026-12-24 — Çift Arka Kamera (`S5K5E8`), `LVMetal` Varsayılanı, 3.5 mm Jak ve `1598`–`1605` Senkronu
- **`2011` (`8e81a4a`):** `lv_metal_plugin=LVMetal` + `,assetsd` eklendi (Fotoğraf `mediaserverd` `sig 11` düzeltmesi).
- **Çift Arka Kamera (`1549`+`1550`–`1572`):** `S5K5E8` `1296×972` @ 30.1 fps + derinlik haritası doğrulandı (`lv_cam_tele=1`; Portre modu 179 `LVMetal.cache` shader gerektirdiği için varsayılan `0`).
- **`1581` `camhot` (`8e81a4a`):** `tulip` `S5K3T1` `0x2d` + `mclk0`/`mclk1` + `30/60/120` fps; hızlı arka↔ön geçiş (`lv_cam_hot=1`) doğrulandı.
- **3.5 mm Kulaklık Jakı (`1277`, `e2ab22f`):** `jk_poll()` `0xF159 & 0x10` anahtar seviyesini + `0xF010 & 0xC0` (`ins_rem_det`/`mbhc_int`) kontrol eder. Canlı tak/çıkar Hoparlör ↔ Kablolu Kulaklık (`INT0_MI2S_RX` + PM660L HPH) geçişi yapar.
- **Upstream `1598`–`1605` (`51458322953`):** `1598-cmdquiet`, `1599-afkeep`, `1600-vfring`, `1601-showdone`, `1602-nodisklog` (HFS+ kök sonunu koruyan opt-in `sweetlog=1`), `1603-shotarm`, `1604-aftap`, `1605-vfskip` senkronlandı.

### 2026-12-24 — Kilometre Taşı: 300 MHz + uV + Kademeli Governor (`2012`/`2017`/`2018`) ve Upstream `1606`–`1609`
- **Güç ve Governor (`2012`, `2017`, `2018`):**
  - `2012-tulip-screen-off-cpu-cap`: `TopazRpm.cpp`'den `lv_gpu_scr_off` dışa aktarılır; ekran kapalıyken Gold + Silver tabana kilitlenir (`lv_cpu_off_cap=1`).
  - `2017-tulip-stop-aggregated`: `aggregated`, `vmd`, `accessoryupdater` ve `ReportCrash` süreçlerine PID başına tek seferlik `SIGSTOP` (`lv_stop_agg=1`); %57.1'lik boşta CPU tüketimi tamamen sıfırlandı (dördü de `LVP`'de %0 doğrulandı).
  - `2018-tulip-300mhz-uv-gradual`: Ekran kapalıyken 8 çekirdek 300 MHz (`GPLL0 ÷ 2`, iki CPU PLL'i de kapalı, `lv_off_l=16`) + uV (Gold `700 mV` / Silver `640 mV`) + kademeli +1 adım governor (`lv_gradual=1`, dokunma boost tavanı `1747 / 1401 MHz`).
- **Upstream Senkronu (`475df28`):** XNU `1606-afgain`, `1607-darkfadepar`, `1608-snsrail` (PM660L L3 3.0 V), `1609-haltrestart` (iOS Kapat / Yeniden Başlat PMIC'e ulaşır); userland `libtopaz-gl.dylib` (`51575697741`: `patch_packedlazy`, `patch_scanfirst`, `patch_lumaboost`; 24 B `LVMetal.cache` dokunulmadı).
- **Pilde doğrulandı (`boot-tulip-gov-1609.img`, ~20M):** Ekran kapalı durgun tüketim **`90.7 mA` ortalama (min `80 mA`, 4000 mAh pilde ~44 saat)** *(önceki ~143–150 mA tabanına kıyasla)*; Gold %94.6 ve Silver %78.5 oranında 300–1401 MHz bandında (2457 MHz sadece %2.4); GPU 299–374 MHz ort. %5.3 (`rec: 0`), 60 Hz VSync (`33.4` ort. / `222` pik `sub/s`), sıcaklık 33–66 °C, 0 panic.

### 2026-12-24 — Kilometre Taşı: Aşama 2 uV (`2019`) ve Yalnızca Kernel Termali (`lv_therm_ios=0`)
- **Neden iOS Termal Kapatılıp Kernel Termali Bırakıldı (`2011`: `lv_therm_ios=0`):** iPhone X (`D22AP`) için ayarlı iOS `thermalmonitord`, SDM636'da 48-54 °C'de uyumsuz 441/1500 mW CPU ve 548 mW GPU sınırı dayatıp Gold'u 1113/1401 MHz'e, GPU'yu 300 MHz'e kilitliyordu. Kapatılınca XNU'nun gerçek SDM636 TSENS sensörlü **`thermal_guard()`** koruması aktif kalır.
- **Aşama 2 uV (`2019`):** Gold `640/684/748/964 mV`, Silver `600/768/880/948 mV` (AGNi CPR tabanının 70-160 mV üstünde).
- **Pilde doğrulandı:** Bekleme `81.8 mA` (`315 mW`, min `73 mA`, ~48.9 sa); ekran açık (`491 sn`) `296.6 mA` (`1120 mW`), `340 sn` `2457 MHz`, `39-69 °C`, `cap 128`, `rec: 0`, `ERR: 0`.

### 2026-12-25 — Kilometre Taşları: GPS/Gizlilik/Saat (`2020`), Verimlilik & Derin Bekleme (`2017`/`2021`), Canlı Hava Durumu & `sapd-ios` (`2022`)
- **GPS, Gizlilik ve Tarih/Saat (`2020`, `libtulip-locfix.dylib`):** `-[CLMescalSigner initInSilo:]` + `CLSilo` bypass ve `lv_pds=1` ile Konum Servisleri menüsü, GPS ve Tarih/Saat ayarları donmadan aktif çalışıyor.
- **Verimlilik & Derin Bekleme (`2017` + `2021`):** `595/600 MHz` PLL-kapalı boşta adım (`l=31`, `652/616 mV`), tam Silver/Gold uV, yalnızca ekran kapalıyken `SIGSTOP`/`SIGCONT` (`coreduetd`, `biomed`, `dasd`, `duetexpertd`) + 10 güvenli daemon ve `sweetlog=0` uyumlu `metrics_thread` yoklaması. Doğrulandı: ekran kapalı CPU `all 7–14` (18× düşüş), `30–31 °C`, **`76 mA`** (`sweetlog=1`) / günlük **`~65–70 mA`**.
- **Canlı Apple Hava Durumu & Cihaz İçi SAP (`2022`, `sapd-ios`):** `sapd-ios` (Go + `ipatool v2.7.0` + Unicorn 2.1.4 + CoreFP) `macos-15-intel`'de cross-build edilip Wi-Fi `backboardd` puller ile `/var/mobile/sapd/`'ye kuruldu (`127.0.0.1:8099/sign`, `200 OK` 501 B imza), `libtulip-mescal.dylib` (`mkpayload_tulip.py`) enjekte edildi. Canlı Hava Durumu cihazda doğrulandı.
- **Canlı App Store Kataloğu (`tulip-store.yml`):** `inject_store.c` (TR `143480-2,29`, `arm64` `nop`/`ret` + iOS 16 encoder yaması) `libtulip-mescal.dylib` içine eklendi. Today/Games/Apps/Arcade/Search Apple `amp-api` üzerinden cihazda canlı açılıyor.

### 2026-12-26 — TulipIPA v2.1, TulipSettings (`2024`), Ön LED & IR (`2025`)
- **TulipIPA v2.1:** Wi-Fi `:8080` paneli (`.ipa` kur/kaldır, CrashReporter, karanlık tema, `idleTimerDisabled`, Uygulamalar).
- **TulipSettings (`2024`):** Canlı `kern.tulip.*` sysctl (Gold/Silver/GPU MHz, sıcaklık, OC/Stok, uV, `cam_tele`, `SWEETLOG`) doğrulandı.
- **Donanım (`2025` + `TulipIR` v2):** PM660L ön beyaz LED (`0x3b300`/`0x3d000`, canlı + oto şarj); IR blaster `GPIO 24` (`NORTH`, mor ışık doğrulandı, TV NEC + Mitsubishi Heavy `ir_mhi`); parmak izi `GPIO 20` reset / `GPIO 72` IRQ.

### 2026-12-27 — GPU Idle (`2026`), Opsiyonel OC (`2028`) & Düzeltmeler
- **GPU (`2026`):** `150/200 MHz` idle + `572 mV` uV doğrulandı; >430 MHz kararsız, tavan `430 MHz`.
- **OC (`2028`):** Varsayılan kapalı (`lv_max_oc=0`). `145 Hz` touch, I2C, DDR/NoC, eMMC ve MM OC OK; `70/75 Hz` DSI PLL SW-reset (`sv_pll[]`) düzeltildi.
- **Diğer:** `2022` AppStore inject kapalı (CPU, Hava Durumu OK); `2025` v3 oto LED + `38.095 kHz` IR; `2027` `lv_cell=0`.

### Opsiyonel OC Tablosu (`2028`, varsayılan `lv_max_oc=0`)
Tüm OC'ler varsayılan kapalı (`lv_max_oc=0`, `=1` ile açılır). Canlı kontrol: `sysctl kern.tulip.oc_state` (ve `TulipSettings`).

| Alt Sistem | Stok | Opsiyonel OC | Güvenlik / Geri Dönüş | Boot-Arg |
|---|---|---|---|---|
| **Ekran (DSI 14nm PLL)** | `60 Hz` (`~200M` MDP) | **`70–75 Hz`** (`300/412.5M` MDP5, uyanırken `0x28/0x10->0x11/0x29`) | Hata olursa ABL `60 Hz`'e döner | `lv_disp_oc=1 lv_disp_hz=70` |
| **Dokunmatik (`NT36672A`)** | `100 Hz` (`10ms`, pri 81) | **`145 Hz`** (`6.9ms`, RT pri 93) | IRQ/poll 145 Hz | `lv_touch_oc=1 lv_touch_hz=145` |
| **Touch I2C (FM+)** | `~330 kHz` (`2 mA`) | **`~900 kHz`** (`450ns`, `8 mA`) | >=3 hatada `330 kHz` stoka döner | `lv_touch_i2c_oc=1` |
| **LPDDR4X (`BIMC`)** | `1296/1804.8 MHz` | **`2112->1862.4->1804.8 MHz`** | RPM'in kabul ettiği en yüksek XBL hızı | `lv_ddr_oc=1` |
| **5x NoC Veri Yolu** | `200/100/50/320/150M` | **`266.7/133.3/100/465/266.7M`** | RPM ACK adımlı; uyku seti stok | `lv_bus_oc=1` |
| **eMMC 5.1 (`SDCC1`)** | `32 KiB` ADMA2 | **`512 KiB`** zincirli (`160/25 us`) | Boot `memcmp` -> `60 KiB` yedek | `lv_emmc_oc=1 lv_emmc_kb=512` |
| **Kamera / JPEG / Venus** | `120–400 MHz` | **`480 MHz`** VFE/CPP/JPEG/Venus, CSI `404`, PHY `269` | `MMPLL7->MMPLL0->GPLL0` kademeli | `lv_mm`/`cam`/`jpeg`/`venus_oc=1` |
| **CPU (`Kryo 260`)** | `1.80 / 1.61 GHz` | **`2.46 / 2.02 GHz`** (`2.21/1.84` touch) | TSENS `thermal_guard()` | `lv_cpu_oc=1` |
| **GPU (`Adreno 509`)** | `430 MHz` | **Stok `430 MHz`** (`150–200M` idle) | `>430 MHz` `tulip`'te kararsız | `lv_gpu_oc=0 lv_gpu_hi=430` |

## Ekran 70 Hz & GPU > 430 MHz OC — Kapatıldı (2026-12-27)
- **Ekran 70 Hz OC (`lv_disp_oc=0`, 60 Hz):** DSI0 PLL 70 Hz çalışıyor ama iOS 16 `D22AP` `CADisplayLink` 60.0 FPS'e kilitli (`sweetfb_vhz=120 sweetfb_lock=0` ile doğrulandı). 30/60 FPS videoda çizgi/titreme yaptığı için kapatıldı; ileride userland ProMotion hook yazılırsa açılır.
- **GPU > 430 MHz OC (`lv_gpu_oc=0`, 430 MHz):** Adreno 509'da `rwcx/rwmx 0x180` + `mem_acc` (`0x1fcf004`) ile 465 MHz'te bile ekran bozulup gidiyor (CPU/ses devam). 430 MHz + 300/150 MHz idle stabil; `2030` sadece `/api/oc` voltaj/fuse okuması bırakır.

### 2026-12-28 — PM660 9V QC 3.0 (`2031`), I2C2 (`2032`), PSCI 1.0 (`2033`) & CX uV
- **GPU/CX uV (`lv_gfx_lvl=0x100`):** `cx=904→804 mV` (`-100 mV`), `mx=948→904 mV` @ 430 MHz doğrulandı.
- **PM660 9V QC 3.0 (`2031`):** `apsd=0x48`, `fcc=2500mA`, `icl=2000mA` ile pil %41'de **+2542 mA (+11.03 W net, ~15 W prizden, 28.0 °C / Die 31.6 °C)** doğrulandı (9V aktif).
- **SMB1351 (`2032`):** `i2c@c176000` (`GPIO 6/7`) `0x08..0x77` taramasında tek çip `0x60` (`FAN53526`) çıktı (`nack(0x1/0/0x60)`); bu kartta SMB1351 boş, tüm hızlı şarj PM660'ta.
- **PSCI 1.0 (`2033`):** `cpu_idle()` `0x22` (CPU Ret + L2 DynRet, `v=0x10000 f=0x3`) ekran kapalı (`g=61918 s=9487`) ve açık (`m=2`, `g=29386 s=5704`) **0 hata**.

### 2026-12-29 — 60 FPS Direct Scanout (`2036`), eMMC Cache (`2034`/`2035`) & 4-Step GPU (`2039`) & HS400 ES (`2040`/`2041`)
- **60 FPS (`2036`, doğrulandı):** `828×1792` için GPU pool + MDP5 QSEED3 direct scanout açıldı: `direct 0 copied 27` → **`direct 53 copied 0`**, **`pool 43/43 MB`**, flush **`633 MB/5s → 32 KB/5s`**, **27 → 53 FPS**, Silver `%90 → %2–8`, `51–53 °C`.
- **eMMC & QC 3.0:** `2034`/`2035` (`lv_emmc_cache=1`), `1611–1619` senkron ve PM660 pik **`+3507 mA (+15.35 W)`** doğrulandı.
- **4-Step GPU (`2039`):** `150/200/300/430 MHz` doğrulandı; >430 MHz (`2037`/`2038`) kapalı.
- **eMMC HS400 ES (`2040`/`2041`):** 14LPP DLL + `RCLK_TOGGLE` (`0x258|=2`), `lv_emmc_hs400=1/2` doğrulandı (`t:3`, `rcg:507` 384/192 MHz DDR, `st:985`, `37.8°C`).
- **Not:** Testlerde `lv_emmc_cache` kapalı tutulmalı; `TulipIPA` `/api/reregister` (7/7 OK).

### 2026-12-30 — Wi-Fi Reboot Fix (`2042`), Upstream `1621–1626`, `TulipIPA` & 4G LTE (`2027`)
- **Wi-Fi (`2042`, doğrulandı):** `topaz_wlan_leave()` + WCN3990 RPM kapatma + PMIC hard reset (`ud_pon_type=7`, `tl_hard_reboot=0`). Üst üste 2 reboot'ta oto bağlandı.
- **eMMC (`2041`):** HS400 ES varsayılan açık (`hs4=2`); `2037`/`2038` silindi.
- **Upstream & 4G (`2027`):** `1621–1626` + `lvfs.py`; Turkcell LTE (`286-01`, `rat=8`) + `IPA v3.1 BAM OK` (`ee0=0x8009f83f`).
- **Diğer:** `TulipIPA` Web/native `FilesVC` (`fs.h`) ve `docs/GPU-OC-POSTMORTEM.md` eklendi.
- **CPU Max UV & Silver Fix (`2043`, doğrulandı):** `1345` `sv_mv_lo < 700` engeli Silver'ı `872 mV`'ta kilitliyordu; `2018` `640/600 mV` tabanı `572 mV`'ı kesiyordu. Tüm tabanlar `560 mV` yapıldı (`Gold 572/584/672/736`, `Silver 572/588/700/720 mV`, `lv_silver_mv_2016=872`). Yük sonrası **`40–42 °C`**, 0 hata (`rec 0/0`).

### 2026-12-31 — Cold-Boot USB 480 Mbps (`2044`), Governor Hold (`2045`) & `TulipSettings` 4G/LTE
- **Cold-Boot USB 480 Mbps WinUSB (`2044`, doğrulandı):** `QUSB2` (`0x0c012000`) `0xb4 &= ~1u` (32-bit, PLL lock `st=30`), `0xc4 &= ~0x40u` (ABL'nin bıraktığı `UTMI_TEST_MUX_SEL` temizlenerek kontrol DWC3'e verildi), `DCTL_CSFTRST` öncesi `QSCRATCH 0x08` `9u` (`PIPE_UTMI_CLK_SEL|PIPE3_PHYSTATUS_SW`, `DEPCMD0 0x401` timeout fix), PM660L `L1 (925 mV)`+`L7 (3.1 V)` RPM oyu ve `0471` EP0 `ENDTRANSFER`. Doğrulanan (`x60`): `u=35/00`, `ds=00039cd8` (HS `U0`), `in=00000000/00000c52`, Windows `VID_1209&PID_0006` (`MI_00`/`MI_01` OK), `lvfs.py ping -> LVFS OK (port 7000)`.
- **CPU/GPU Governor Hold (`2045`) & Default USB (`x62`, doğrulandı):** `2044` default `tl_rpm=1, tl_ep0=1` (ek `tl_usb_*` gerekmez). `2045`: CPU `cd_hold=6` (600 ms), `cd_touch_ms=1800`, 595 MHz iniş `<25%`/600 ms (kalış `<40%`); GPU `gcool=5/6/8` (`18%/12%`). `TulipSettings` native 4G/LTE kartı + APN + 4G Log sekmesi eklendi (`cell.h`).

### 2027-01-01 — PSCI Phase 2 Gold 1-3 `CPU_OFF/ON` (`2047`, `x73`)
- **PSCI Phase 2 Gold 1-3 CPU_OFF/ON (`2047`, `x73`, doğrulandı):** Ekran kapalıyken (3 sn sonra) Gold 1-3 (`0x101..0x103`) `PSCI_CPU_OFF (0x84000002)` ile kapatılır (`300075 0 0 0`, 31–33 °C), uyanışta `PSCI_CPU_ON (0xC4000003)` ile geri açılır (`tl_psci_off=1`, `kern.tulip.psci_off`/`p2_state`). `quiesceCPU()->haltCPU()`, `ml_cpu_can_exit()`, `ARM_CPU_ON_SLEEP_PATH`, Gold 0 `0x22` koruması, DVFS freeze (`tulip_p2_busy`), `thread_bind(Gold 0)`, `CNTV_CTL_EL0=0`/`ICC_IGRPEN1_EL1=0` + `PSCI_AFFINITY_INFO` ile **6 ardışık turda 18/18 (%100)** doğrulandı.
- **PSCI Phase 2 v2 Silver 1-3 (`2047`, `x75`, doğrulandı):** `psci_off=3/4` ile Gold 1-3 + Silver 1-3 (`0xEE`, **8→2 çekirdek**) kapatılır; cluster-bazlı `0x22` korumasıyla **4 turda 24/24 (%100)** (`tl_psci_off=3` günlük + `TulipSettings` `P2 6-Core`).
- **Bloat Trim (`2017`, `x74`):** 6 daemon (`wifip2pd`, `analyticsd`, `diagnosticd`, `assistantd`, `parsec-fbf`, `geoanalyticsd`) + `lv_bg_duty=6`.
- **Arka Plan Uygulama Koruma (`2048`, `x76`, doğrulandı):** `0xDEAD10CC` öldürmesi engellendi (`tl_no_dead10cc=1`, `YouTube[273]` canlı doğrulandı), UI app'lere 256 MB arka plan RAM tabanı (`tl_app_bg_mb=256`), `2017`'ye `wifianalyticsd` eklendi.
- **Bildirim İzni Susturucu (`notif_quiet.m`, `422a9b4`, doğrulandı):** `libtopaz-inject.dylib` içinde `UNUserNotificationCenter`/`UIApplication` swizzle ile YouTube bildirim spam'i susturuldu; 45 sn `tulip-inject.yml` (`d4d80db`), `userland-tulip.yml` (`08e1f26`) ve `kernel.development.tulip`/`TULIP:` markalaması (`0d9ba36`) eklendi.
- **Donanımsal GPS / GNSS (`2049`, `x77` + `gps_bridge.m`, doğrulandı):** `CommCenter` açmadan isteğe bağlı `QMI LOC` (`kern.tulip.gps_ctl`/`gps_fix`) -> `libtulip-locfix.dylib` (`CLSimulationManager`) + `TulipSettings` anahtarı; açık havada Wi-Fi kapalıyken **29/35 uydu, 36.2 dB-Hz, ±3 m** doğrulandı.

### 2027-01-02 — 4G/LTE Veri, Safari & YouTube (`2046`, `x81` + `cell_sc_bridge.m`)
- **Canlı Doğrulandı:** `IPA v2.6L` + `QMI_IPA` + `en1` + `cell_sc_bridge.m` (`kern.tulip.cell_state` -> `SCDynamicStore` `IPv4`/`DNS`/`Global`) ile Wi-Fi kapalıyken Safari ve YouTube 4G LTE üzerinden çalışıyor.
- **`ctl=2` Koruması (`2046`):** Aktif oturum (`tulip_cell_data && wds_pkt_handle != 0`) varken `ctl=2` artık oturumu sıfırlayıp `err=26` üretmiyor.
- **Kalıcı Offline RTC (`2050`, `x82`, doğrulandı):** `sweet_rtc_set()` PM660 SPMI yazma reddinde (`-4`) offseti `/private/var/db/tulip_rtc_off` içine kaydediyor; sonraki açılışlarda `lavender_userland_install()` sonunda `rtc_raw + off` ile saat `1970`e düşmeden geri yükleniyor.
- **`TulipControl` Uygulaması (`userland/tulip-control`, doğrulandı):** Büyük butonlu iOS Kontrol Merkezi tarzı uygulama — canlı 5 çubuk sinyal göstergesi, 4G Veri & GPS aç/kapa, Wi-Fi/BT durumu, Parlaklık ve Fener.
