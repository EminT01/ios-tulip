# xnu/patches-tulip-adapted — the patch series (`tulip-16k-mixed`)

<!-- STATUS-2026-12-21-START -->
> **Güncel Proje Durumu (2026-12-21 — Aktif dal: `tulip-16k-mixed`)**
> - **Çalışanlar (Canlı Doğrulandı):** iOS 16.7.16 (`20H392`, D22AP) 16K Gold + 4K Silver (`TOPAZ_MIXED`); XTRM CPU OC Gold **2.457 GHz** (`2008`, `L=128`) + Silver **2.016 GHz** (`2009`, `L=96/105`); Adreno 509 GPU + A509 ECO fix (`c440c7f`, `430 MHz`, `2dba212` `LVMetal`/Mesa); **Arka (`S5K2L7`) + Ön (`S5K3T1`) Kamera video & fotoğraf çekim/kayıt** (`LVMC0003` boş cache ile beyaz-negatif çözüldü); WCN3990 Wi-Fi; TAS2557 Ses (`audio_ios=1`); Ekran 60Hz + Backlight; Safari; Haptics; Temiz journaled HFS+ (`2007`, `22747 MiB`); Saat UTC+3 `Europe/Istanbul` (`2010` v2).
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

Everything the active `tulip-16k-mixed` port changes in Apple's kernel lives in
`xnu/patches-tulip-adapted/` as ordered `git`-style patches. CI
(`.github/workflows/xnu-tulip-mixed.yml`) checks out `apple-oss-distributions/xnu` at
`xnu-8796.141.3`, applies the patches **in filename order**, and builds the
`DEVELOPMENT ARM64 SWEET` kernel with `TOPAZ_MIXED=1` (`kernel.development.sweet`).

> The legacy 4K `VINCE` patch series (`xnu/patches/`, `0001..0459`) remains untouched on the `main`
> branch for historical reference.

## How the series is organised

| Range / Patch | Origin | What it does |
|---|---|---|
| `0001..1454` | `ios-lavender` upstream sync | `MACHINE_CONFIG=SWEET`, `TOPAZ_MIXED` (16K Gold + 4K Silver), Adreno 5xx GPU + SweetSurface, Wi-Fi (WCN3990), ADSP/Audio, Modem, SPMI, display/backlight/keys, DVFS |
| `1500-tulip-tas2557` | `tulip` | TAS2557 speaker amplifier support for Redmi Note 6 Pro |
| `1501-tulip-mgreset` | `tulip` | MobileGestalt cache reset helper |
| `1502-tulip-usb-susphy` | `tulip` | USB SUSPHY handling for SDM636 / `tulip` |
| `2000-tulip-silver-sdm636` | `tulip` | SDM636 Silver cluster (4× Kryo 260 Silver) support |
| `2001-tulip-mix-kernel-threads-only` | `tulip` | `TOPAZ_MIXED` thread placement constraint |
| `2002-tulip-wide-ram` | `tulip` | Wide RAM layout (`0x40000000`, `0xbeac0000`, `tulip-ram-holes`) |
| `2003-tulip-wide-ram-gpu-pool` | `tulip` | Wide RAM GPU memory pool placement |

Upstream `1xxx-lavender-*.patch` filenames are intentionally preserved so future syncs from
`ios-lavender` stay clean and traceable.

## Writing a patch (rules learned the hard way)

1. Generate every patch against the tree *after* all earlier patches are applied, using `diff -U3`
   or `git diff` with at least **3 lines of exact context** on each side. `git apply` is strict.
2. **Never use `diff -U0`.** Without context a hunk only matches line numbers and can land inside
   the wrong function.
3. Keep tulip-specific patches numbered in the `15xx` / `2xxx` ranges (above upstream `0001..1454`)
   so upstream syncs do not collide with local patches. Never renumber merged patches.
4. Test locally with `patch -p1 --forward --dry-run` and `git apply --check` on a clean `xnu`
   checkout before pushing; CI is the final verification.
5. Check `git branch --show-current` before every push — always work on `tulip-16k-mixed` and leave
   `main` untouched.

## Key boot-args (`tulip-16k-mixed`)

| Argument | Effect |
|---|---|
| `cpus=8` | Enable all 8 cores (4× Gold 16K + 4× Silver 4K) |
| `lv_mix_e=1 lv_mix_auto=1 lv_mix_slots=65536` | Enable `TOPAZ_MIXED` Silver 4K scheduling |
| `lv_silver_dvfs=1 lv_silver_lmax=96` | Silver cluster DVFS & max PLL multiplier |
| `lv_cpu_mv_2208=1000` | Gold cluster voltage ceiling |
| `gpu=1 lv_gpu_dvfs=1 lv_gpu_hi=430 lv_gpu_dvfs_up=35` | Adreno 509 GPU + DVFS tuning |
| `sweetfb_hz=60 sweetbl=1 sweetkeys=1` | 60 Hz display, backlight, hardware keys |
| `wifi=1 modem=1 adsp=1 audio=1 audio_ios=1` | Wireless, modem, and audio stack |
| `lv_stall=8` | Stall threshold tuning |
| `lv_isp=0 lv_ave=0` | Disable camera ISP and AVE |
| `rd=ufsroot0 ufsrw=1 rootrw=1` | Mount HFS+ rootfs read-write |

> Keep total `CMDLINE` **≤ 484 bytes** (`mkpayload_tulip.py` appends ` lv_fwpa=0x42840000`, 19 bytes;
> hard limit is 503 bytes).
