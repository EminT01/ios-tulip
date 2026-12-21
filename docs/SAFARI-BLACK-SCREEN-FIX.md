# Safari Siyah Web Sayfası Sorunu — Kök Neden ve Çözüm

> Güncel proje durumu: [README → Status](../README.md#status)

## Belirti
- Safari'nin yerel arayüzü (adres çubuğu, sekmeler, klavye, durum çubuğu) ve diğer tüm iOS uygulamaları normal render ediliyordu.
- Yalnızca Safari web içeriği (`com.apple.WebKit.GPU` IOSurface tile'ları) tamamen siyahtı; sayfa arka planda normal yükleniyordu (mavi yükleme çubuğu doluyordu).
- Kernel `WKDBG` loglarında `com.apple.WebKit.GPU` tüm `BGRA` (`0x42475241`) viewport tile'larını (`828x1024`, `828x392`, `828x1416`) `opt=0` ile kilitleyip tek bir bellek sayfasına bile dokunmadan (`uppn=0, nz=0`) bırakıyordu.

## Kök Neden
1. **P3 Gamut → 2-Plane Format 35 (`0x23`) Uyumsuzluğu:**
   - `tulip-mixed-gpu-cam.adt` içindeki `/product` düğümü gerçek iPhone X (`D22AP`) DeviceTree'sinden kopyalandığı için `artwork-display-gamut = "P3"` değerini taşıyordu.
   - iOS, P3 (geniş renk) ekran gördüğünde `WebKit.GPU` / `QuartzCore` için 2-plane'lik 10-bit geniş renk formatı (**format 35 / `0x23`**, 4+1 = 5 byte) istiyordu.
   - `SweetSurface` ise tek-plane `BGRA` yüzey döndürdüğü için `QuartzCore` yüzey doğrulamasında başarısız olup formatı `-1` (geçersiz) işaretliyordu; `WebKit.GPU` yüzeye hiç piksel yazmadan çıkıyordu.
   - `ios-lavender/tools/mkadt.py` bu yüzden `/product` kopyalarken `artwork-display-gamut` değerini açıkça `"sRGB"` olarak eziyordu.

2. **`MobileGestalt` Önbellek Tuzağı (Kritik):**
   - `artwork-display-gamut` değeri iOS'un ilk açılışında `/private/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist` dosyasına önbelleklenir.
   - Mevcut (önceden P3 ile boot edilmiş) bir rootfs üzerinde yalnızca ADT'yi `sRGB` yapmak **yetmez**; iOS önbellekten eski `P3` değerini okumaya devam eder.
   - Kalıcı çözüm için `sRGB` ADT ile birlikte ya `com.apple.MobileGestalt.plist` silinmeli ya da temiz rootfs (`ios16-root-fixed.simg`) **ilk boot'tan itibaren** `sRGB` ADT ile açılmalıdır.

## Uygulanan Kalıcı Düzeltme
- `tools/mkadt_tulip_mixed.py`: `/product` düğümünde `artwork-display-gamut = "sRGB"` zorunlu kılındı.
- `tulip-mixed-gpu-cam.adt`: `sRGB` ile güncellendi.
- **Doğrulama:** Temiz `ios16-root-fixed.simg` + `tulip-test-srgb-full.img` (36 MB, `sRGB` ADT + `userland-out-sync1454`) ile Safari web sayfaları (`example.com`) sorunsuz render edildi.
- **Yan etki:** Redmi Note 6 Pro (`tulip`) paneli zaten sRGB olduğu için görsel bir kayıp yoktur.
