# xnu/patches-tulip-adapted — the patch series (`main`)

> Current status: [README → Status](../README.md#status) · Build & flash guides: [GUIDE.md](../docs/GUIDE.md) (EN) / [REHBER.md](../docs/REHBER.md) (TR)

Everything the active `main` port changes in Apple's kernel lives in
`xnu/patches-tulip-adapted/` as ordered `git`-style patches. CI
(`.github/workflows/xnu-tulip-mixed.yml`) checks out `apple-oss-distributions/xnu` at
`xnu-8796.141.3`, applies the patches **in filename order**, and builds the
`DEVELOPMENT ARM64 SWEET` kernel with `TOPAZ_MIXED=1` (`kernel.development.sweet`).

> The legacy 4K `VINCE` patch series (`xnu/patches/`, `0001..0459`) remains untouched on the `old-main`
> branch for historical reference.

## How the series is organised

| Range / Patch | Origin | What it does |
|---|---|---|
| `0001..1609` | `ios-lavender` upstream sync | `MACHINE_CONFIG=SWEET`, `TOPAZ_MIXED` (16K Gold + 4K Silver), Adreno 5xx GPU + `LVMetal`/SweetSurface, Wi-Fi & BT (WCN3990), ADSP/Audio + 3.5 mm jack (`1277`), Modem, Camera ISP/VFE/CPP + hot-switch (`1581`), SPMI/PMIC Power Off & Restart (`1609`), opt-in `SWEETLOG` (`1602`), DVFS |
| `1500-tulip-tas2557` | `tulip` | TAS2557 speaker amplifier support for Redmi Note 6 Pro |
| `1501-tulip-mgreset` | `tulip` | MobileGestalt cache reset helper |
| `1502-tulip-usb-susphy` | `tulip` | USB SUSPHY handling for SDM636 / `tulip` |
| `2000-tulip-silver-sdm636` | `tulip` | SDM636 Silver cluster (4× Kryo 260 Silver) support |
| `2001-tulip-mix-kernel-threads-only` | `tulip` | `TOPAZ_MIXED` thread placement constraint |
| `2002`–`2003-tulip-wide-ram*` | `tulip` | Wide RAM layout (`0x40000000`, `0xbeac0000`, `tulip-ram-holes`) & GPU memory pool |
| `2004`–`2005-tulip-camera*` | `tulip` | `S5K2L7` rear (AF + `GRBG` Bayer), `S5K3T1` front, `S5K5E8` depth camera bring-up |
| `2006-tulip-gpu-memacc` | `tulip` | Adreno 509 GPU memory accelerator tuning |
| `2007-tulip-hfs-safe` | `tulip` | Journaled HFS+ 16 MiB tail reserve + periodic sync (`0` corruption) |
| `2008`–`2009-tulip-*-oc-*` | `tulip` | Gold 2.457 GHz (`L=128`) & Silver 2.016 GHz (`L=105`) CPU overclock tables |
| `2010-tulip-tz-istanbul` | `tulip` | Timezone symlink helper (`Europe/Istanbul`) |
| `2011-tulip-defaults` | `tulip` | Kernel-side hardware & power defaults (`tulip_defaults=0` to disable) |
| `2012-tulip-screen-off-cpu-cap` | `tulip` | Caps Gold & Silver clusters to floor clocks while display is off |
| `2013-tulip-ipa-installer` | `tulip` | Bundles `/Applications/TulipIPA.app` on-device `.ipa` installer |
| `2014-tulip-migration-fix` | `tulip` | Clears first-boot Data Migration loop (`tulip_fix_mig=1`) |
| `2015-tulip-bt-env` | `tulip` | Injects WCN3990 `BT_HCI_TRANSPORT` UART1 environment for `bluetoothd` |
| `2016-tulip-aks-quiet` | `tulip` | Silences repetitive AKS `0x0` kernel log spam |
| `2017-tulip-stop-aggregated` | `tulip` | One-shot `SIGSTOP` for idle background CPU hogs (`aggregated`, `vmd`, `ReportCrash`, etc.) |
| `2018`–`2019-tulip-*uv*` | `tulip` | Screen-off 8-core 300 MHz (`GPLL0 ÷ 2`, CPU PLLs off), Stage 2 undervolt & gradual governor |
| `2020-tulip-locationd-fix` | `tulip` | Injects `libtulip-locfix.dylib` into `locationd` (unblocks Privacy & Security + Location Services) & enables `lv_pds=1` GNSS bridge |

Upstream `1xxx-lavender-*.patch` filenames are intentionally preserved so future syncs from
`ios-lavender` stay clean and traceable.

## Writing a patch (rules learned the hard way)

1. Generate every patch against the tree *after* all earlier patches are applied, using `diff -U3`
   or `git diff` with at least **3 lines of exact context** on each side. `git apply` is strict.
2. **Never use `diff -U0`.** Without context a hunk only matches line numbers and can land inside
   the wrong function.
3. Keep tulip-specific patches numbered in the `2xxx` range (above upstream `0001..16xx`)
   so upstream syncs do not collide with local patches. Never renumber merged patches.
4. Test locally with `patch -p1 --forward --dry-run` and `git apply --check` on a clean `xnu`
   checkout before pushing; CI is the final verification.
5. Check `git branch --show-current` before every push — always work on `main` and leave
   `old-main` untouched.

## Boot-args (`main`)

All hardware, camera, Bluetooth, GPU, governor, and standby settings are compiled in as defaults by
**`2011-tulip-defaults.patch`** (see [docs/BOOT-ARGS.md](../docs/BOOT-ARGS.md) for the full tunable catalog).
Only the standard XNU/userland launch arguments need to be passed on `CMDLINE` (see [GUIDE.md](../docs/GUIDE.md)):

| Optional Override | Effect |
|---|---|
| `lv_cpu_max_l=94 lv_silver_lmax=84` | Disable default CPU overclock (stock SDM636 1.80 / 1.61 GHz clocks) |
| `sweetlog=1` | Enable persistent `SWEETLOG` ring in the last 16 MB of `userdata` (off by default via `1602`) |
| `lv_cam_tele=1` | Enable rear secondary depth sensor (`S5K5E8`) for dual-camera testing |
| `tulip_defaults=0` | Disable `2011` built-in defaults for manual bisecting |

> Keep `CMDLINE` at **≤ 588 bytes**. `mkpayload_tulip.py` appends ` lv_fwpa=0x42840000` (19 bytes);
> the hard limit is 607 bytes and the script stops if it is exceeded.
