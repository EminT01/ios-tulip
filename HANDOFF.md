# ios-tulip — Devir Teslim Notu

Son güncelleme: 2026-12-07

## Proje

Redmi Note 6 Pro (`tulip`, SDM636) üzerinde gerçek iOS 16.7.16 (20H392, iPhone X userland).
XNU xnu-8796.141.3, `ios-sweet` (SM7150) ve vince (Redmi 5 Plus) portlarının türevi.
Her şey `xnu/patches/` içindeki yama serisi; CI (`xnu-tulip.yml`) derler.

## Mevcut durum (özet)

SpringBoard çalışıyor: kilit ekranı, ana ekran, uygulamalar açılıyor, dokunma ve tuşlar çalışıyor.
RAM 2518 MiB (wide). 8 çekirdek. Rootfs `userdata` üzerinde HFS+ (journaled). 32 stok uygulama
`/Applications` içine kopyalanıyor (`tools/mkiosroot.sh`).

### Çalışıyor
- Boot zinciri: ABL → shim → XNU → eMMC (SDHCI v5, ADMA2, ~31 MiB/s) → HFS+ root → launchd → SpringBoard
- SMP 8 çekirdek (`cpus=8 tulipcpu=1`), GICv3, no-LSE atomikler
- Ekran: CPU ile çizim; 1125x2436 @3x, 750x1334 (iPhone 8), XR (828x1792), 2x notch boyutları
- Dokunma: NVT NT36672A, yazılım I2C poll thread'i (0422/0423); tuşlar PM660 üzerinden
- Wide RAM: ADT delikleri (0412/0414), loader payload'ı taşıyor

### Açık / bilinen sorunlar
1. **Dokunma gecikmesi: ÇÖZÜLDÜ** (0446-0459, 2026-12-07). Sebep `fb_threads` değil, yazılım I2C hızıydı:
   yarım bit 50 us idi, 65 baytlık okuma ~90 ms sürüyordu (poll periyodu 83 ms, bırakma geç).
   - 0448: `touchi2c=us` (yarım bit); 0449: yalnızca ilk N slotu oku (`touchfingers=1..10`, 6 bayt/slot);
     0450: `TIME` log satırı (i2c okuma süresi) ve `touchspin=1` (parmak basılıyken uyku yerine spin);
     0451: `touchcpu=N` poll thread'ini CPU N'e bağlar (çekirdekler açılınca);
     0454: ölçülen değerler **çekirdek varsayılanı** oldu (aşağıdaki tabloya bak).
   - Sonuç: `touchi2c=1 touchfingers=2` ile okuma ~0,79 ms, dokunma raporu 65-105 Hz (ort. ~86 Hz,
     `failed 0`); eski durum ~12 Hz.
   - **`touchcpu=N` KULLANMA.** 0451'in `thread_bind()` + `thread_block()` çağrısı yarış (race) içeriyor:
     hedef çekirdek hazır değilse thread sonsuza kadar bloke kalıyor ve dokunma ölüyor. 49/50 Hz'in
     "bazen çalışıp bazen ölmesi" bu yüzdendi — aynı imaj bir açılışta çalışıp diğerinde çalışmıyordu.
     `touchspin=1` de benzer: bir çekirdeği sürekli tutup render ile yarışıyor.
   - **Çalışan profil (tulip-60-stable):** `sweetfb_hz=60 fb_threads=6`, `touchcpu`/`touchspin` YOK.
     60 Hz'de dokunma 65-74 Hz, kararlı. `touchfingers=2` = en fazla 2 parmak.
2. **Klavye** tuşları bazen kaydolmuyor (aynı sorunun parçası olabilir).
3. **Kırmızı bar `rdar://45025538`: ÇÖZÜLDÜ** (750x1334). `--w750` gerçek iPhone 8 kimliği sunar
   (`iPhone10,1`/`D20AP`, subtype 1334, radius 0, `home-button-type 1`, X'e özel proplar düşürülür).
   Fiziksel Home yok → `sweetvolhome=1` (0437): **ses kısma = Home**. AssistiveTouch kilit ekranını
   açmaz. Denenip işe yaramayanlar: IOMobileGraphicsFamily plist, negatif `tulipfb_top`, XR boyutu
   (çok yavaş), X kimliği + `home-button-type 2` (bar geri geliyor).
4. **Hız / ekran Hz**: GPU yok, CPU ile çizim. `sweetfb_hz=60` varsayılan; 31-59 arası değerler de 60
   gibi davranır (`fFlushTicks = (hz>=60||hz==0) ? 1 : 60/hz`). Panel 75 Hz'e kadar çıkabilir ama gerçek
   FPS'i timer değil **backboardd'ın kare üretmesi** belirliyor; Hz yükseltmek tek başına UI'yı
   hızlandırmıyor. 0457 ile `tulipfbtime=1`: `TULIP FB TIME: ticks N shown M -> F fps`; ölçümde timer
   ~58 Hz ama `shown` düşük → asıl kazanç GPU'da (`gpu-test`).

### Çekirdek varsayılanları (0454/0459 — boot-arg gerekmez)

| Ayar | Varsayılan |
|---|---|
| `touchi2c` | 1 µs (okuma 0,79 ms) |
| `touchfingers` | 2 slot |
| `touchpoll` | 1000 µs |
| `touchprio` | 60 (`touchprio=0` kapatır) |
| `tulipfb_top` | 88 |
| `sweetfb_hz` | 60 |
| `fb_threads` | 6 (mkboot) |

**Kullanma:** `touchcpu` (race → dokunma ölür), `touchspin` (CPU'yu yer, render ile yarışır).

### Log altyapısı (0455-0459)
- `tulipnvtlog=1` olmadan `TULIP NVT` satırı basılmaz (0455 `tt_nvt_limit` = 0, 0456 `tt_nvt_on` = `!= 0`).
- 0458: NVT printf'leri artık `sweet_console_muted = 0` yapmıyor → `sweetfb_noconsole=1` gerçekten susuyor.
- 0459: `sweetlog=1` yoksa `tulip_log_append()` hemen döner (4 MiB ring'e kopyalama ve eMMC flush yok).
- Özet: cmdline'a hiçbir log argümanı yazmazsan ekranda ve arka planda hiçbir log maliyeti yoktur.
5. **Pil**: SPMI okuması boot'u donduruyor → `sweetbattery=0` zorunlu, yüzde sabit.
6. **Uygulamalar ana ekranda görünüyor mu**: LaunchServices kaydı doğrulanmadı (userdata
   yeniden yazıldıktan sonra kontrol et).
7. **İnternet yok**: Wi-Fi uygun değil (tulip için sürücü yok); USB ethernet yolu deneniyor.

## Ekran kapatma ve parlaklık (`screen` dalı, 0466/0467/0472)

- Arka ışık PM660L WLED bloğu: SPMI slave 25, ctrl `0xd800`, sink `0xd900`. Parlaklık 12 bit,
  3 string, `BRT<n>_LSB/MSB` = sink `0x57/0x58 + 0x10*n`; modül `0xd846` bit 7; SYNC `0xd947`.
- 0467 ekran kapatmada WLED'i söndürüyor ve `SetBrightness` (selector 73, 0..4095) ekliyor.
- **İlk engel (0472):** `sweetbattery=0` profilinde açılışta `sweet_spmi_init=-2` dönüyor ve SPMI hattı
  hazır olmuyor; 0466 dökümü ile 0467 yazmaları `-1` dönüyor. 0472 hattı ilk kullanımda (user client
  thread'i, boot thread'i değil) bir kez açıyor (cihazda doğrulandı: `brought up on demand, rc=0`).
- **İkinci engel (0473):** 0466/0467 PM660L için SID 25, PM660 için SID 24 kullanıyordu. SPMI SID'i 4 bit,
  PPID 12 bit (SID bit 11:8), yani bu PPID'ler hiçbir APID ile eşleşemez ve her okuma bus'a varmadan
  düşer (`no answer`). Device tree'lerde WLED `pmic@3` (SID 3) altında; 0473 SID 3'e geçiyor, SID 2'yi
  yalnızca dökümde okuyor.
- **Sıradaki olası engel:** `sweet_spmi_write()` observer kanalından yazıyor; observer penceresi
  salt-okunur olabilir. Döküm cevap verip yazılan seviye geri okunurken değişmiyorsa APPS'ın sahibi
  olduğu periferiklere owner kanalından (`chnls`) yazmak gerekir.
- 0472 ayrıca SYNC'i mainline qcom-wled gibi yapıyor (önce `0x07`, sonra `0x00`; 0467 yalnızca `0x00`
  yazıyordu) ve her yazmadan sonra BRT0'ı okuyup logluyor.
- Test: açılışta güç tuşuyla ekranı kapat/aç. Logda şunlar aranır: `TULIP WLED: SPMI lane brought up on
  demand, rc=0`, `TULIP WLED` register dökümü (`BRT0_LSB`, `MODULE_EN`), `TULIP FB: backlight off, level
  rc=0 module rc=0`, `TULIP WLED: level N written, string 0 reads back N`. `sweetlog=1` ile SYSTEM
  bölümünden okunur.
- Yapılmadı: panelin kendisini uyutmak (DCS 0x28/0x10 için DSI komut yolu çekirdekte yok).
- Bilinmeyen: iOS parlaklık kaydırıcısı hangi IOMobileFramebuffer yoluyla gelir; selector 73'ü yalnızca
  özel userland çağırır. Cihazda doğrulanmadı.
- Derleme: `gh workflow run xnu-tulip.yml -R EminT01/ios-tulip --ref screen` (yayın `latest` yalnızca
  `main` için güncellenir).

## USB (0432-0436), en son iş

- DWC3 3.00a `0x0a800000`, QSCRATCH `0x0a8f8800`, QUSB2 PHY `0x0c012000` (msm8996 yerleşimi:
  PLL_STATUS 0x38, TUNE1 0x80, POWERDOWN 0xb4, TEST1 0xb8, PLL_TEST 0x04), GCC `0x100000`.
- ABL GDSC/saatleri açık bırakıyor, PHY ayarlı ama kapalı (`0x23`), kontrolcü durmuş.
- 0434 PHY'yi uyandırıyor (PLL kilitleniyor). ep0 `DEPSTARTCFG` geçiyor ama `SET_EP_CONFIG`
  zaman aşımına uğruyordu → 0435 UTMI'yi PIPE saati seçiyor (`GENERAL_CFG` +0x08 bit8). **Çalıştı:** PLL kilitli, ep0 zaman aşımı yok, host `bus reset` gönderiyor (event 0x101) ama CONNECTDONE gelmiyor, PC tarafı tepkisiz. 0436: tüm device event'leri, saniyelik DSTS/DCTL dökümü, 4/8/12. sn'de RUN_STOP ile yeniden bağlanma.
- Test: `tulipusbd=2` ile aç; logda `QSCRATCH GENERAL_CFG before/after`, `ep0 cmd 0x1 timeout`
  yokluğu ve `TULIP USB: running` ara. Windows'ta ECM sürücüsü yok: usbipd-win + WSL veya Linux.
- Tasarım: CDC-ECM `ue0` 192.168.7.2/24, PC 192.168.7.1, log UDP 192.168.7.1:5140 (`nc -ukl 5140`).

## Çalışan referans cmdline (iPhone 8 modu, log yok — tulip-60-stable)
`tulipfb_w=750 tulipfb_h=1334 vincefb_fill=1 sweetvolhome=1 fb_threads=6 sweetfb_hz=60 sweetbattery=0 cpus=8 tulipcpu=1 touchprobe=3 sweetfb_noconsole=1`
(cmdline sınırı 608 bayt; dokunma ayarları çekirdek varsayılanı; `touchcpu`/`touchspin` YOK).
Fastboot çökerse: recovery + `adb push` + `dd` ile `mmcblk0p58` (boot), userdata `mmcblk0p64`.
USB düşerse (`adb offline`): kablo çıkar-tak, ya da cihazı kapat + USB çıkar + OrangeFox aç + sonra tak.

### USB: bulgular (0436-0440, 2026-12-06)
- PHY kilitli, DWC3 çalışıyor, ep0 SETUP kurulu (`ep0 cmd 0x6 status 1` = zaten aktif). PC **hiçbir testte** cihazı görmedi.
- Kablosuz boot'ta da aynı `0x301/0x101/...` olay dizisi çıkıyor → olayları PC üretmiyor.
- `tulipusbq=1` (FS) HS'deki early-suspend/suspend'i kaldırıyor; `tulipusbq=2` (PHY soft reset) etkisiz.
- Şüphe: D+ pull-up ve HS sürücüsü `vdda-phy-dpdm` (PM660L **L7**, ~3.1 V) besliyor; L7 RPM regülatörü
  (SPMI değil). 0440 SPMI probu: PM660L LDO'ları arbiter tablosunda **yok** ("no APID") → SPMI ile
  okunamaz/yazılamaz. Açmak için RPM (SMD `rpm_requests`, kaynak `ldob` id 7, `swen`=1) oyu gerekir.
- Doğrulanmadı: L7 gerçekten kapalı mı bilmiyoruz.

## Canlı log olmadan log okuma (SYSTEM bölümü)
Konsol logu `userdata`'ya değil **SYSTEM bölümüne** yazılır (`mmcblk0p61`, blok 0x220000, 4 MiB ring,
magic `TULIPLOG01`, "TULIP LOG: console log flusher active" satırı). Recovery'den `dd` ile çekip
`TULIP USB` satırlarını ayıkla. Eski `sweet-log-pull.sh` (SWEETLOG, userdata sonu) bu yeri okumaz.

## Build ve flash

```
gh workflow run xnu-tulip.yml -R EminT01/ios-tulip --ref main
# artifact tulip-payload -> zip
NAME=tulip-wide EXTRA="sweetbattery=0 fb_threads=4" bash ~/mkboot.sh <zip>
fastboot flash boot \\wsl.localhost\Ubuntu\home\emint\<img>
fastboot reboot
```
Payload adları: tulip, tulip-wide, tulip-s2, tulip-wide-s2, tulip-xr, tulip-wide-xr, tulip-wide-se,
tulip-wide-w750. `FILL=1` ekranı genişliğe yayar. `mkboot.sh` repoda `tools/mkboot.sh`.

Rootfs: `ios-root.yml` → `ios16-root.img` → `img2simg` → `fastboot flash userdata`
(**userdata silinir**; efs/persist/modem'e asla yazma).
Yerelde düzenleme: `mount -t hfsplus -o loop,rw,force`.

## Öğrenilen dersler

- `git apply` en az 3 satır birebir bağlam ister; `conf/files` ağaçlar arasında farklı → düzenleme,
  `.c` dosyasını `tulip_sdhci.c`'ye `#include` et.
- Yeni dosya yamasında her satıra `+` ve hunk sayısını yeniden hesapla.
- Push + dispatch iki koşu birbirini iptal edebilir; GitHub 502 koddan bağımsız hata verebilir.
- `deviceTreeP` fiziksel adres olmalı (0191); Xiaomi LK kernel/ramdisk adreslerini yok sayıyor.
- Stop hook'taki "unpushed commits" uyarısı sık yanlış alarm; `git ls-remote` ile doğrula.

## Yol haritası

1. **GPU (Adreno 509)** — `gpu-test` dalında, Gemini yürütüyor (`tulipgpu=1..6`, 0449/0453 ora adanmış).
   `main`'e dokunmadan ayrı dalda devam. GPU açılırsa CPU renderer darboğazı kalkar ve 49 Hz kapanı da biter.
2. USB ep0 çalıştır → UDP canlı log → ECM ile internet (D+ pull-up / PM660L L7 açık soru).
3. Gerçek pil yüzdesi (PM660 SPMI).
4. Ayarlar'da Erişilebilirlik çöküyor, Tarih ve Saat donuyor.
5. Uzun vadede: Wi-Fi, BT, ses, kamera (Apple ISP ile uyumsuz → pratikte imkânsız).
