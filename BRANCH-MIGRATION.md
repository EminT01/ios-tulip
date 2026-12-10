# `lavender-16k-mixed` Dalı Geçiş Rehberi (Redmi Note 6 Pro / `tulip`)

Bu dal, `zaken9090/ios-lavender` deposundaki **16K Gold + 4K Silver (`TOPAZ_MIXED`)**, **Gold PLL/OSM frekans yükseltme (1747 MHz)**, **Adreno/LVMetal**, **SPMI pil kilidi**, **WCN3990 Wi-Fi**, **Ses** ve **Venus Video Decode** altyapısını `EminT01/ios-tulip` yapısına taşır.

## Yapılan değişiklikler
1. **`shim-tulip/` (600 MHz kilidi ve 16K Gold0 açılışı):**
   - `shim-tulip/mmu16k.c`: Gold0 için 16K sayfa boyutlu MMU (Note 6 Pro `0x85600000–0x94bfffff` carveout ve `0x9d400000` splash FB bölgeleri korunarak).
   - `shim-tulip/gold_clock.c` / `.h`: OSM 200 MHz + `PLL_GOLD` (`L=91` → **1747.2 MHz** stok voltajda güvenli tepe).
   - `shim-tulip/shim.c` & `build.py`: `TULIP_16K=1` ile Silver0 üzerinden PSCI `CPU_ON` ile Gold0 (`0x100`) uyandırılır, Silver0 `PSCI_CPU_OFF` ile kapatılır ve `tulip-boot-16k.img` üretilir.
2. **`tools/mkadt_tulip_mixed.py`:**
   - Mevcut `tulip` ADT'sini `TOPAZ_MIXED` düzenine çevirir (`cpu0..3` = Gold `0x100..0x103` `'P'`, `cpu4..7` = Silver `0x000..0x003` `'E'`).
3. **`xnu/patches-lavender/` ve `userland/lavender-*`:**
   - `ios-lavender`'ın tüm XNU yamaları (`1000–1363`), `LVMetal`/`Mesa`/`GPU` userland dosyaları ve `docs/lavender/` teknik planları eklendi.
4. **`.github/workflows/xnu-tulip-mixed.yml`:**
   - `MACHINE_CONFIG: SWEET`, `TOPAZ_MIXED=1` ile 16K+4K karma çekirdeği derler.

## Kendi depona uygulama
```bash
git checkout -b lavender-16k-mixed
# Paketi repo köküne açıp dosyaları üzerine yaz, ardından:
git add -A
git commit -m "feat: port ios-lavender 16K+4K mixed granule, Gold clock, LVMetal & drivers"
git push -u origin lavender-16k-mixed
```

## İlk test adımı (600 MHz ve 16K doğrulama)
```bash
python3 tools/mkadt_tulip_mixed.py tulip.adt tulip-mixed.adt
python3 shim-tulip/build.py stock_boot.img shim-tulip/tools payload.bin
fastboot boot shim-tulip/out/tulip-boot-16k.img
```
Ekranda `GOLD_L: 91`, `GOLD_MHZ: 1747` ve `MPIDR: 0x100` göründüğünde Gold0 16K + 1747 MHz ile başarıyla devralmış demektir.
