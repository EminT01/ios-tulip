# `tulip-16k-mixed` Dalı Geçiş ve Temizlik Notu (Redmi Note 6 Pro / `tulip`)

<!-- STATUS-2026-12-21-START -->
> **Güncel Proje Durumu (2026-12-21 — Aktif dal: `tulip-16k-mixed`)**
> - **Çalışanlar (Canlı Doğrulandı):** iOS 16.7.16 (`20H392`, D22AP) 16K Gold + 4K Silver (`TOPAZ_MIXED`); XTRM CPU OC Gold **2.457 GHz** (`2008`, `L=128`) + Silver **2.016 GHz** (`2009`, `L=96/105`); Adreno 509 GPU + A509 ECO fix (`c440c7f`, `430 MHz`, `2dba212` `LVMetal`/Mesa); **Arka (`S5K2L7`) + Ön (`S5K3T1`) Kamera video & fotoğraf çekim/kayıt** (`LVMC0003` boş cache ile beyaz-negatif çözüldü); WCN3990 Wi-Fi; TAS2557 Ses (`audio_ios=1`); Ekran 60Hz + Backlight; Safari; Haptics; Temiz journaled HFS+ (`2007`, `22747 MiB`); Saat UTC+3 `Europe/Istanbul` (`2010` v2).
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

Bu dal (eski adıyla `lavender-16k-mixed`), `zaken9090/ios-lavender` deposundaki **16K Gold + 4K Silver (`TOPAZ_MIXED`)**, **Gold PLL/OSM frekans yükseltme (1747 MHz)**, **Adreno 509 GPU / Mesa / LVMetal**, **WCN3990 Wi-Fi**, **Ses (TAS2557)** ve **Modem** altyapısını `EminT01/ios-tulip` projesine taşır.

> **`main` dalına dokunulmaz:** Eski 4K `VINCE` portu (`main`) ilk çalışan sürüm olarak olduğu gibi korunur. Tüm aktif geliştirme `tulip-16k-mixed` dalında yürütülür.

## Tamamlanan Adımlar

1. **`shim-tulip/` (16K Gold0 açılışı ve 1747 MHz):**
   - `shim-tulip/mmu16k.c`: Gold0 için 16K MMU (`0x85600000–0x94bfffff` carveout ve `0x9d400000` splash FB korunarak).
   - `shim-tulip/gold_clock.c` / `.h`: OSM 200 MHz + `PLL_GOLD` (`L=91` → **1747.2 MHz**).
   - `shim-tulip/shim.c` & `build.py`: `TULIP_KA=0x48000000` ile Gold0 (`0x100`) devralır, `tulip-boot-16k.img` üretilir.
2. **`tools/mkadt_tulip_mixed.py` & `tulip-mixed-gpu.adt`:**
   - `TOPAZ_MIXED` CPU düzeni (`cpu0..3` Gold `0x100..0x103`, `cpu4..7` Silver `0x000..0x003`), wide RAM (`0x40000000`, `0xbeac0000`, `tulip-ram-holes`), `@2x` 828×1792 tuval ve Safari düzeltmesi (`artwork-display-gamut = "sRGB"`).
3. **`xnu/patches-tulip-adapted/`:**
   - `ios-lavender` `0001..1454` yamaları + tulip'e özel `1500..2003` yamaları (TAS2557, MobileGestalt reset, USB SUSPHY, SDM636 Silver, wide RAM + GPU havuzu).
4. **`userland/lavender-*` ve `.github/workflows/`:**
   - `xnu-tulip-mixed.yml` (`MACHINE_CONFIG=SWEET`, `TOPAZ_MIXED=1`) ve `userland-lavender.yml` (`lavender-gpu`, `lavender-mesa`, `lavender-metal`).
5. **Dal adı ve temizlik:**
   - Eski deneme dalları (`diag-webkit-surf`, `gpu-test`, `ram-wide-0412`, `bisect-notouch`, `gpu-smmu-lavender`, `lavender-fark-analizi`, `modem-fw-read`, `screen`) temizlendi; aktif dal `lavender-16k-mixed` → **`tulip-16k-mixed`** olarak yeniden adlandırıldı.

## Neden Bazı Yerlerde `lavender` Adı Korunuyor?

- **ADT `compatible = "xiaomi,lavender"`:** Çekirdek sürücüleri bu dizeye göre eşleştiği için değiştirilmez.
- **Upstream yamalar ve userland klasörleri (`1xxx-lavender-*.patch`, `userland/lavender-*`):** `ios-lavender` upstream güncellemelerini sorunsuz çekebilmek için orijinal adlarıyla tutulur.

## Güncel Paketleme ve Doğrulama

Günlük derleme, repack ve flash komutları için [REHBER.md](REHBER.md) dosyasına bak.
