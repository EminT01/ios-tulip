# Safari Siyah Web Sayfası Sorunu — Kök Neden ve Çözüm

<!-- STATUS-2026-12-21-START -->
> **Güncel Proje Durumu (2026-12-21 — Aktif dal: `tulip-16k-mixed`)**
> - **Çalışanlar (Canlı Doğrulandı):** iOS 16.7.16 (`20H392`, D22AP) 16K Gold + 4K Silver (`TOPAZ_MIXED`); XTRM CPU OC Gold **2.457 GHz** (`2008`, `L=128`) + Silver **2.016 GHz** (`2009`, `L=96/105`); Adreno 509 GPU + A509 ECO fix (`c440c7f`, `430 MHz`, `2dba212` `LVMetal`/Mesa); **Arka (`S5K2L7`) + Ön (`S5K3T1`) Kamera video & fotoğraf çekim/kayıt** (`LVMC0003` boş cache ile beyaz-negatif çözüldü); WCN3990 Wi-Fi; TAS2557 Ses (`audio_ios=1`); Ekran 60Hz + Backlight; Safari; Haptics; Temiz journaled HFS+ (`2007`, `22747 MiB`); Saat UTC+3 `Europe/Istanbul` (`2010` v2).
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

## Belirti
- Safari'nin yerel arayüzü (adres çubuğu, sekmeler, klavye, durum çubuğu) ve diğer tüm iOS uygulamaları normal render ediliyordu.
- Yalnızca Safari web içeriği (`com.apple.WebKit.GPU` IOSurface tile'ları) tamamen siyahtı; sayfa arka planda normal yükleniyordu (mavi yükleme çubuğu doluyordu).
- Kernel `WKDBG` loglarında `com.apple.WebKit.GPU` tüm `BGRA` (`0x42475241`) viewport tile'larını (`828x1024`, `828x392`, `828x1416`) `opt=0` ile kilitleyip tek bir bellek sayfasına bile dokunmadan (`uppn=0, nz=0`) bırakıyordu.

## Kök Neden
1. **P3 Gamut → 2-Plane Format 35 (`0x23`) Uyumsuzluğu:**
   - `tulip-mixed-gpu.adt` içindeki `/product` düğümü gerçek iPhone X (`D22AP`) DeviceTree'sinden kopyalandığı için `artwork-display-gamut = "P3"` değerini taşıyordu.
   - iOS, P3 (geniş renk) ekran gördüğünde `WebKit.GPU` / `QuartzCore` için 2-plane'lik 10-bit geniş renk formatı (**format 35 / `0x23`**, 4+1 = 5 byte) istiyordu.
   - `SweetSurface` ise tek-plane `BGRA` yüzey döndürdüğü için `QuartzCore` yüzey doğrulamasında başarısız olup formatı `-1` (geçersiz) işaretliyordu; `WebKit.GPU` yüzeye hiç piksel yazmadan çıkıyordu.
   - `ios-lavender/tools/mkadt.py` bu yüzden `/product` kopyalarken `artwork-display-gamut` değerini açıkça `"sRGB"` olarak eziyordu.

2. **`MobileGestalt` Önbellek Tuzağı (Kritik):**
   - `artwork-display-gamut` değeri iOS'un ilk açılışında `/private/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist` dosyasına önbelleklenir.
   - Mevcut (önceden P3 ile boot edilmiş) bir rootfs üzerinde yalnızca ADT'yi `sRGB` yapmak **yetmez**; iOS önbellekten eski `P3` değerini okumaya devam eder.
   - Kalıcı çözüm için `sRGB` ADT ile birlikte ya `com.apple.MobileGestalt.plist` silinmeli ya da temiz rootfs (`ios16-root-fixed.simg`) **ilk boot'tan itibaren** `sRGB` ADT ile açılmalıdır.

## Uygulanan Kalıcı Düzeltme
- `tools/mkadt_tulip_mixed.py`: `/product` düğümünde `artwork-display-gamut = "sRGB"` zorunlu kılındı.
- `tulip-mixed-gpu.adt`: `sRGB` ile güncellendi.
- **Doğrulama:** Temiz `ios16-root-fixed.simg` + `tulip-test-srgb-full.img` (36 MB, `sRGB` ADT + `userland-out-sync1454`) ile Safari web sayfaları (`example.com`) sorunsuz render edildi.
- **Yan etki:** Redmi Note 6 Pro (`tulip`) paneli zaten sRGB olduğu için görsel bir kayıp yoktur.
