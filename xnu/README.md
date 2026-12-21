# xnu/patches-tulip-adapted — the patch series (`tulip-16k-mixed`)

> Güncel proje durumu: [README → Status](../README.md#status)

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

> Keep `CMDLINE` at **≤ 588 bytes**. `mkpayload_tulip.py` appends ` lv_fwpa=0x42840000` (19 bytes);
> the hard limit is 607 bytes and the script stops if it is exceeded.
