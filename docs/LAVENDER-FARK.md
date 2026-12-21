# ios-lavender ile fark analizi (tulip)

<!-- STATUS-2026-12-21-START -->
> **Güncel Proje Durumu (2026-12-21 — Aktif dal: `tulip-16k-mixed`)**
> - **Çalışanlar (Canlı Doğrulandı):** iOS 16.7.16 (`20H392`, D22AP) 16K Gold + 4K Silver (`TOPAZ_MIXED`); XTRM CPU OC Gold **2.457 GHz** (`2008`, `L=128`) + Silver **2.016 GHz** (`2009`, `L=96/105`); Adreno 509 GPU + A509 ECO fix (`c440c7f`, `430 MHz`, `2dba212` `LVMetal`/Mesa); **Arka (`S5K2L7`) + Ön (`S5K3T1`) Kamera video & fotoğraf çekim/kayıt** (`LVMC0003` boş cache ile beyaz-negatif çözüldü); WCN3990 Wi-Fi; TAS2557 Ses (`audio_ios=1`); Ekran 60Hz + Backlight; Safari; Haptics; Temiz journaled HFS+ (`2007`, `22747 MiB`); Saat UTC+3 `Europe/Istanbul` (`2010` v2).
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

Bu belge **kod değişikliği içermez**. `zaken9090/ios-lavender` (Redmi Note 7, SDM660, iOS 16.7.16, commit `685719b`) ile bu proje (Redmi Note 6 Pro, SDM636) arasındaki farkları ve lavender'dan tulip'e aktarılabilecek fikirleri listeler.

> **Uyarı:** Aşağıdaki lavender adresleri SDM660 içindir. SDM636 aynı ailedendir ve birçok adres aynıdır, ama her birini tulip'in device tree'sine ve çalışan yamalarına karşı **doğrulamak gerekir**. "Hipotez" yazan her şey denenmemiştir.

## 1. Durum tablosu

| Alan | tulip | lavender | Not |
|---|---|---|---|
| SpringBoard + dokunmatik | Çalışıyor | Çalışıyor | Aynı panel/IC (NT36672A) |
| USB | Kurtarma/ADB yolu, ECM planı, PHY elle uyandırılıyor | Tek vendor arayüzü, WinUSB, log + komut | Bölüm 2 |
| GPU | `gpu-test` dalında, SMMU adımında takılı | Adreno 512, Mesa freedreno, çalışıyor | Bölüm 3 |
| Metal | Yok (GPU'ya bağlı) | LVMetal: AIR → Iridium → SPIR-V → Mesa ir3 | GPU'dan sonra |
| Gold küme saati | 1401 MHz, 1593 MHz'e ulaşıldı | OSM RCG ile 2208 MHz'e kadar | Bölüm 4 |
| SPMI / pil | İlk SPMI okumada takılma, `sweetbattery=0` gerekli | `spmi_byte()` ile çalışıyor | Bölüm 5 |
| Ekran | CPU gölge + ölçekleme (0393) | MDP doğrudan, QSEED3 ölçekleme | Bölüm 7 |
| Wi-Fi / Modem / Ses / BT | Başlanmadı | Wi-Fi, ses, BT (A2DP) çalışıyor; modem şebekeye kayıt oluyor | Bölüm 8 |

## 2. USB (en yüksek kaldıraç)

**Temel fark:** lavender `fastboot boot` ile açılır. ABL az önce DWC3'ü kullandığı için PHY ve GDSC zaten açıktır, denetleyici device modunda ve durmuş haldedir. lavender kodu PHY'ye hiç dokunmaz. tulip `fastboot flash boot` kullanıyor; ABL USB'yi kapatıyor ve PHY ile L7 elle uyandırılmak zorunda kalıyor (yamalar 0434–0453, 0468–0472).

**Hipotez 1:** tulip'te `fastboot boot` denenebilir. Bilinmeyenler: bootloader'ın bunu destekleyip desteklemediği, görüntü boyutu sınırı (lavender'da max-download 768 MB).

Adresler iki telefonda aynı görünüyor (doğrulanacak): DWC3 `0x0a800000`, QSCRATCH `0x0a8f8800`, QUSB2 PHY `0x0c012000`.

lavender'ın VBUS zorlaması:
- `QSCRATCH_HS_PHY_CTRL` (0x10): bit20 `UTMI_OTG_VBUS_VALID`, bit28 `SW_SESSVLD_SEL`
- `SS_PHY_CTRL` (0x30): bit24 `LANE0_PWR_PRESENT`

lavender DWC3 sırası: `DCTL.CSFTRST` → olay tamponu (polled) → `DCFG` high speed, adres 0 → `DEVTEN=7` → `DEPSTARTCFG` → ep0 OUT/IN `SETEPCONFIG` (512, bağlantıda 64) → `SETTRANSFRESOURCE` → `DALEPENA=3` → SETUP başlat → QSCRATCH VBUS → `DCTL.RUN_STOP`.

Kullanım tarafı: lavender CDC-ECM yerine tek vendor arayüzü kullanıyor (bulk IN `0x81` log halkası, bulk OUT `0x01` komut), Microsoft OS 2.0 / WinUSB tanımlayıcılarıyla, yani Windows'ta sürücü gerekmez. Komutlar: `lv:ping`, `lv:reset` (PSCI SYSTEM_RESET), `lv:fastboot`, `lv:shot` (ham framebuffer). PC tarafı `tools/usblog.py`. tulip'in mevcut planı ECM + usbipd-win/WSL; WinUSB yaklaşımı bu bağımlılığı kaldırır.

`lv:fastboot`: PM660 PON kayıtları SPMI ile yazılıyor. `SOFT_RB_SPARE 0x88f` bit 7:1 = 2, `PS_HOLD_RST_CTL2 0x85b` bit 7, `PS_HOLD_RST_CTL 0x85a` = 1, sonra PS_HOLD (`0x010ac000`) düşük.

Referans dosyalar: `xnu/src/gen_usb.py`, `xnu/src/sweet_usb.c.in`.

## 3. GPU (`gpu-test`, adım 8b, SMMU takılması)

tulip'te `0472-tulip-gpu-smmu-isolate.patch` şunları yapıyor: `SMR0 = (1<<31)|(0x7fff<<16)` (tüm SID'ler), sCR0 (ofset 0, CLIENTPD) yazımı, S2CR0 (0xc00) yazımı, CBAR0 (0x1000) ve CB0_SCTLR (0x8000) okuması. Son commit'ler ("avoid WZR stores to SMMU", "isolate SMMU register hang") takılmanın bu bölgede olduğunu gösteriyor.

lavender GPU-PLAN adım 4 tarifi (özet): SMMU global alanı hipervizör tarafından emüle ediliyor; **yalnızca düz asm `ldr`/`str` çalışıyor** (derleyicinin `ldp`/writeback erişimleri takılıyor), yalnızca **NUMSMRG altındaki girişler** (lavender'da 3) geçerli, attach-impl-defs yok. `SMR0` tam bir SID'e ayarlanıyor, `S2CR0 → CB0`, `CB0` M kapalı, ardından `GFSR` 0 olmalı.

**Hipotez 2 (tulip için):** geniş maske yerine tam SID kullanmak, sCR0'a yazmamak (lavender belgeleri yazdığını söylemiyor), her erişimi düz asm `ldr`/`str` ile yapmak. Önce NUMSMRG okunmalı.

Diğer lavender dersleri:
- **GX rayı:** önce RPM üzerinden oy verilmeli (smpb3 vlvl) ve BHS (lavender'da `0x506e01c`) açılıp clamp kaldırılmalı. Aksi halde GX clamp'i kaldırınca ekran ve dokunmatik duruyor. tulip'te 0452 GLINK-RPM istemcisi var, aynı oy için kullanılabilir.
- Zap: PAS 13, firmware payload'ın ramdisk yuvasında taşınıyor (asla commit edilmez).
- `gpu_hwcg=0` takılmaları durdurdu. Kurtarma Linux `a5xx_recover` örnek alınarak yazıldı. `eagl.c` -O1'de kalmalı.
- Zombi IOSurface wired-memory düzeltmesi wired belleği 1700 MB'tan 219 MB'a indirdi. tulip'in ~2.5 GB RAM'inde bu kritik olabilir.
- GPU 300 MHz ile sınırlı; 600 MHz denemesi takıldı.
- lavender tabanı ios-topaz `TopazAdreno`; tulip kendi `vince_adreno.c`'sini kullanıyor. **Adreno 509 değerleri doğrulanmalı** (lavender A512).

## 4. Gold küme saati

Kayıtlar aynı: PLL `0x17816000`, RCG cfg `0x17811054`, cmd `0x17811050`. tulip 0350 ile GPLL0'a park edip L=0x49'da (1401.6 MHz) kilitliyor; 0362 ile 1593 MHz'e çıkıyor.

lavender eklemeleri:
- OSM RCG `0x179d1130` (update `0x179d112c`): 149 → 599 MHz
- Hız bini: sigorta `0x784130` bit 31:29
- L tablosu 58/73/91/102/112/115 (2207 MHz)
- Gold rayı PM660 S3: SPMI'de 0x40'a **tek iki baytlık yazım** (S2 takip ediyor; tek baytlık yazımlar yok sayılıyor)
- 2208 MHz, stok açık-döngü geriliminin ~80 mV altında çalışıyor; bilinen marj yok
- Termal harita: TSENS 1 = Silver, 3–6 = Gold çekirdekleri, 8 = GPU. `mk_thermal*` koruma var.

**Dikkat:** SPMI arbiter'ı `lv:poke` ile elle sürmek telefonu resetledi. Taklit etmeyin.

## 5. SPMI / pil

tulip'te ilk SPMI pil okuması açılışı donduruyor (`sweetbattery=0` zorunlu). Bu bir teşhis değil, **karşılaştırma önerisi**.

lavender'ın çalışan `spmi_byte()` mantığı:
- Çevre birimi (peripheral) için tablo girişi eşleşen kanalı seç (core `0x0800f000` + 0x800), AP'ye ait olanı tercih et (cnfg `0x0800a000` + 0x700, owner == 0).
- Yazma: `chnls 0x08400000 + 0x8000*ch`; okuma: `obsrvr 0x09400000 + 0x8000*ch`.
- cmd = `(op<<27)|(reg<<4)`; durum bit0 = bitti, bit 3:1 = hata.

tulip yalnızca observer üzerinden okuyor; 0413/0426 APID aramasını önbelleğe alıp beklemeyi 20 ms'ye indiriyor. Karşılaştırılacak noktalar: kanal seçimi, owner kontrolü, okuma yolu. lavender'ın PM660 yakıt göstergesi `0x41A0..` V ve I veriyor; şarj kayıtları lavender HARDWARE.md'de.

## 6. Dokunmatik

Aynı IC (NT36672A). lavender TLMM'de yükselen kenarı latch'liyor (`INTR_CFG 0x76`, GIC yok) ve kenarda okuyor: boştaki `kernel_task` %14 → %6, okuma 1.3 ms, 8.3 ms'de bir rapor. tulip 1000 µs'de bir yoklama, 2 slot (0.79 ms okuma, 65–105 Hz). Kenar-latch isteğe bağlı iyileştirme.

## 7. Granül ve ekran

**Granül:** lavender CORES.md §5: ana ekranda yalnızca Gold + 16K ≈ 44.5–45.2 fps, 4K 4-Gold 33.9, 4K 8 çekirdek 32.7–34.1 (GPU yolunda, CPU'ya bağlı). tulip 4K çekirdek + 8 çekirdek çalışıyor. Önce tulip Gold çekirdeklerinde `ID_AA64MMFR0_EL1.TGran16` doğrulanmalı; karma granül belgesi `docs/MIXED-GRANULE.md`.

**Ekran:** lavender MDP GPU karelerini doğrudan gösteriyor, QSEED3 1125x2436 → 1080x2340 ölçekliyor (`mk_qseed.py`, `mk_mdp.py`). tulip CPU gölge + ölçekleme kullanıyor (0393). Aday: donanım ölçekleme (GPU gelince anlamlı).

`screen` dalı için okunmamış lavender referansları: `mk_wled.py`, `mk_wledlog.py`, `mk_blcurve.py`, `mk_bllog.py`, `mk_blprops.py`, `mk_panelsleep.py`, `mk_sleepramp.py`, `mk_wakeramp.py`, `mk_wakefresh.py`.

## 8. Henüz başlanmayanlar

tulip'te Wi-Fi, modem, ses ve BT başlanmadı. tulip'in vince WLAN yığını (0120–0179) farklı bir çip içindir. lavender referansları: `mk_modem*.py`, `mk_wlan*.py`, `mk_audio*.py`, `mk_bt*.py`.

Önerilen sıra: modem (MBA yolu) + RPM oyları → Wi-Fi → ses → BT.

lavender durumu: Wi-Fi uçtan uca çalışıyor (~3.7 Mbit/s); ses: hoparlör, mikrofonlar, haptik (jak sürüyor); BT: A2DP çalışıyor; modem şebekeye kayıt oluyor ama SOS gösteriyor, çünkü Apple imzalı baseband etkinleştirme bileti (BAA) yok. Metal, GPU'nun çalışmasına bağlı.

## 9. Önerilen sıra

1. `fastboot boot` denemesi (kod gerektirmez, hızlı sonuç).
2. `gpu-test`: SMMU'yu tam SID + düz asm ile yeniden dene, önce NUMSMRG oku.
3. GX rayı için RPM oyu (0452 istemcisi).
4. SPMI okuma yolunu lavender ile karşılaştır, `sweetbattery` sorununu çöz.
5. WinUSB log arayüzü.
6. Gold saati / DVFS, kenar-latch dokunmatik, granül kontrolü.

## 10. Kurallar (lavender'dan)

Apple firmware, IPSW içeriği, IMEI/seri numaraları, persist ve satıcı firmware'i asla commit edilmez; efs/persist/modem bölümlerine yazılmaz.

## Kaynak

https://github.com/zaken9090/ios-lavender (commit `685719b`): `docs/METAL-PLAN.md`, `HARDWARE.md`, `GPU-PLAN.md`, `CORES.md`, `MODEM-PLAN.md`, `AUDIO-PLAN.md`, `BT-PLAN.md`, `xnu/src/gen_usb.py`, `xnu/src/sweet_usb.c.in`.
