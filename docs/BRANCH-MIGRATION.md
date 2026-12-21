# `tulip-16k-mixed` Dalı Geçiş ve Temizlik Notu (Redmi Note 6 Pro / `tulip`)

> Güncel proje durumu: [README → Status](../README.md#status)

Bu dal (eski adıyla `lavender-16k-mixed`), `zaken9090/ios-lavender` deposundaki **16K Gold + 4K Silver (`TOPAZ_MIXED`)**, **Gold PLL/OSM frekans yükseltme (1747 MHz)**, **Adreno 509 GPU / Mesa / LVMetal**, **WCN3990 Wi-Fi**, **Ses (TAS2557)** ve **Modem** altyapısını `EminT01/ios-tulip` projesine taşır.

> **`main` dalına dokunulmaz:** Eski 4K `VINCE` portu (`main`) ilk çalışan sürüm olarak olduğu gibi korunur. Tüm aktif geliştirme `tulip-16k-mixed` dalında yürütülür.

## Tamamlanan Adımlar

1. **`shim-tulip/` (16K Gold0 açılışı ve 1747 MHz):**
   - `shim-tulip/mmu16k.c`: Gold0 için 16K MMU (`0x85600000–0x94bfffff` carveout ve `0x9d400000` splash FB korunarak).
   - `shim-tulip/gold_clock.c` / `.h`: OSM 200 MHz + `PLL_GOLD` (`L=91` → **1747.2 MHz**).
   - `shim-tulip/shim.c` & `build.py`: `TULIP_KA=0x48000000` ile Gold0 (`0x100`) devralır, `tulip-boot-16k.img` üretilir.
2. **`tools/mkadt_tulip_mixed.py` & `tulip-mixed-gpu-cam.adt`:**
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

Günlük derleme, repack ve flash komutları için [REHBER.md](../REHBER.md) dosyasına bak.
