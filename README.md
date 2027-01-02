<div align="center">

# ios-tulip

**iOS 16.7.16 running natively on a 2018 Android phone**

Xiaomi Redmi Note 6 Pro (`tulip`) · Snapdragon 636 · Adreno 509

![iOS](https://img.shields.io/badge/iOS-16.7.16_(20H392)-black?logo=apple)
![XNU](https://img.shields.io/badge/XNU-8796.141.3-blue)
![SoC](https://img.shields.io/badge/SoC-SDM636-red?logo=qualcomm&logoColor=white)
![Status](https://img.shields.io/badge/status-research_project-orange)
[![Kernel CI](https://github.com/EminT01/ios-tulip/actions/workflows/xnu-tulip-mixed.yml/badge.svg?branch=main)](https://github.com/EminT01/ios-tulip/actions/workflows/xnu-tulip-mixed.yml)

[Build & flash guide (EN)](docs/GUIDE.md) · [Rehber (TR)](docs/REHBER.md) · [Handoff (EN)](docs/HANDOFF.md) · [Devir Teslim (TR)](docs/HANDOFF-TR.md) · [About](docs/ABOUT.md) · [Boot-args](docs/BOOT-ARGS.md)

</div>

---

Apple's open-source XNU kernel, built from source with a patch series, boots the iPhone X
(`D22AP`) userland (`launchd`, `backboardd`, SpringBoard, Safari and system apps) directly on the
phone's own hardware. No emulation, no virtual machine.

> [!WARNING]
> Research project, not a daily driver. Installing the iOS root filesystem **erases Android's
> `userdata` partition**. Kernels in this port overclock the CPU by default (2.457 / 2.016 GHz; pass `lv_cpu_max_l=94 lv_silver_lmax=84` for stock clocks). Use at your own risk. Code-signing is relaxed — **do not enter sensitive passwords or install untrusted IPAs**.

## Status

_Last updated: 2027-01-01_

| | Feature | Notes |
|:-:|---|---|
| ✅ | SpringBoard, apps, keyboard, Safari | [Safari black-screen write-up](docs/SAFARI-BLACK-SCREEN-FIX.md) |
| ✅ | 8 cores | 4× Gold (16K pages) 300 MHz–2.457 GHz + 4× Silver (4K) 300 MHz–2.016 GHz; gradual governor + 600 MHz PLL-off + uV (`2018`/`2019`/`2021`) & kernel-only thermal (`lv_therm_ios=0`) |
| ✅ | GPU | Adreno 509 (150/200/300/430 MHz 4-step governor (`2039`), `-100 mV` CX uV via `lv_gfx_lvl=0x100`), `LVMetal` + Mesa, `2036` 828×1792 GPU pool + MDP5 QSEED3 direct scanout (`direct 53 copied 0`, `pool 43 MB`) |
| ✅ | Display, touch, haptics | 1080×2280, 60 Hz, `@2x` 828×1792 canvas |
| ✅ | Camera | Rear (`S5K2L7`) + front (`S5K3T1`), photo, video, fast hot-switch (`lv_cam_hot=1`); rear depth (`S5K5E8`) verified |
| ✅ | Wi-Fi, audio, modem | TAS2557 amp, 3.5 mm jack (`1277`/`1280`), `2042` Wi-Fi reboot fix (`topaz_wlan_leave` + PMIC hard reset `ud_pon_type=7`) |
| ✅ | Storage | eMMC 5.1, journaled HFS+, `2040`/`2041` HS400 + Enhanced Strobe (`lv_emmc_hs400=2` default ON, 384/192 MHz DDR), `2034` telemetry, `2035` HW write cache (`lv_emmc_cache=1`, keep OFF on test builds) |
| ✅ | Kernel-side default boot-args | patch `2011` (`tulip_defaults=0` to disable) |
| ✅ | Bluetooth | WCN3990 UART1 @ 3.2 Mbit/s, A2DP audio (`tulip-mixed-gpu-cam-bt.adt`, `2015`) |
| ✅ | On-device IPA installer | `TulipIPA.app` (`2013`) — installs decrypted `.ipa`s; `notif_quiet.m` silences repeated notification prompts |
| ✅ | Power & standby | 300 MHz + 600 MHz PLL-off + uV (`2018`/`2019`/`2021`), idle `SIGSTOP` (`2012`/`2017`) → **~65–70 mA** daily (`76 mA` w/ log) & **~297 mA** active; PSCI 1.0 `0x22` Retention (`2033`), PSCI Phase 2 6-Core Gold+Silver `CPU_OFF/ON` (`2047`, 8→2 cores), app keepalive `0xDEAD10CC` (`2048`), PM660 9V QC 3.0 Fast Charge `+3507 mA / +15.35 W` (`2031`), Power/Sync/Fastboot/TWRP (`2029`) |
| 🧪 | Portrait mode | Dual rear + depth verified (`lv_cam_tele=1`); renderer needs A509 `LVMetal.cache` |
| ✅ | GPS / Location, Privacy & Date/Time | `libtulip-locfix.dylib` (`2020`) + `lv_pds=1` — Location Services, Date/Time & offline HW GNSS (`2049` QMI LOC, ±3 m) & persistent RTC offset (`2050`) work |
| ✅ | Apple Weather & App Store (on-device SAP) | Live Weather & App Store catalog/search via `sapd-ios` (Unicorn+CoreFP) + `libtulip-mescal.dylib` (`inject_mescal` + `inject_store`, TR `143480-2,29`; App Store inject off by default to save CPU) |
| ⚡ | Opt-in OC (`2028`) | Default OFF (`lv_max_oc=0`); opt-in unlocks **145 Hz** touch + **900 kHz** I2C, **DDR/NoC**, **512 KiB** eMMC, **480 MHz** VFE/CPP/JPEG/Venus, 70 Hz DSI & >430 MHz GPU closed (`lv_disp_oc=0 lv_gpu_oc=0`) |
| ✅ | Cold-boot USB (WinUSB) | `2044` 480 Mbps HS (`QUSB2 0xc4` `UTMI_TEST_MUX_SEL` clear + `QSCRATCH 9u` + PM660L `L1/L7`), `VID_1209&PID_0006` (`usblog.py` + `lvfs.py` port 7000) |
| ✅ | 4G / LTE cellular data | `IPA v2.6L` + `QMI_IPA` + `en1` + `cell_sc_bridge.m` (`SCDynamicStore`) — Safari, YouTube & `TulipControl` verified over LTE |
| ❌ | Cellular calls/SMS, App Store GET, USB `lockdownd` | Baseband activation / `fairplayd.H2` (use `TulipIPA` for `.ipa` installs) |

✅ works · 🧪 in testing · 🟡 partial · ❌ not working

## On the device

<p align="center">
  <img src="docs/images/device/lockscreen.jpg" width="24%" alt="Lock screen">
  <img src="docs/images/device/home.jpg" width="24%" alt="Home screen with TulipIPA, iSH and sideloaded apps">
  <img src="docs/images/device/safari-github.jpg" width="24%" alt="Safari showing this repository">
  <img src="docs/images/device/youtube.jpg" width="24%" alt="YouTube video playback">
</p>
<p align="center">
  <img src="docs/images/device/camera.jpg" width="24%" alt="Camera app, rear sensor">
  <img src="docs/images/device/wifi.jpg" width="24%" alt="Wi-Fi settings">
  <img src="docs/images/device/bluetooth.jpg" width="24%" alt="Bluetooth settings with paired devices">
  <img src="docs/images/device/home-2.jpg" width="24%" alt="Home screen, stock apps">
</p>
<p align="center">
  <img src="docs/images/device/appstore.jpg" width="24%" alt="Live Apple App Store catalog">
  <img src="docs/images/device/weather.jpg" width="24%" alt="Live Apple Weather forecast">
</p>
<p align="center"><sub>Real photos of a Redmi Note 6 Pro running iOS 16.7.16: lock screen, SpringBoard, Safari, YouTube, camera, Wi-Fi, Bluetooth, App Store and Weather.</sub></p>

## How it boots

```mermaid
flowchart LR
    A[Android bootloader<br/>ABL] --> B[shim-tulip<br/>16K MMU, Gold clock]
    B --> C[XNU 8796<br/>+ patch series]
    C --> D[HFS+ root<br/>on eMMC]
    D --> E[launchd]
    E --> F[backboardd<br/>SpringBoard]
    T[Device tree<br/>ADT] -.-> B
    U[GPU userland<br/>Mesa] -.-> F
```

### Architecture

![ios-tulip architecture overview](docs/images/architecture.svg)

## Quick start

**You need:** an unlocked `tulip`, WSL or Linux (~60 GB free for the one-time rootfs build) with `clang`, `lld`, `llvm` and Python 3, `fastboot`, your phone's stock `boot.img` and 7 GPU/sensor firmware files from MIUI.

1. **Download prebuilt binaries** (`kernel.development.sweet`, `tulip-mixed-gpu-cam-bt.adt`, `topaz-userland.zip`, `tulip-ipa.zip`) from the [latest release](https://github.com/EminT01/ios-tulip/releases/latest) — or build them yourself via GitHub Actions (`xnu-tulip-mixed.yml`, `userland-lavender.yml`, `tulip-ipa.yml`).
2. **Build & flash the root filesystem** once (downloads the official iPhone X 16.7.16 IPSW, extracts & normalizes APFS/IM4P images, builds a journaled HFS+ volume with `tools/mkiosroot.sh`, applies `sweet-root-tweaks.py` + `sweet-root-fixes.py`, and outputs `ios16-root.simg`):
   ```bash
   NO_LOCALE=1 NO_TZ=1 bash tools/build-ios-root-local.sh ~/iosroot-build
   ```
3. **Pack, build and flash** `boot.img`: follow [GUIDE.md](docs/GUIDE.md) (EN) or [REHBER.md](docs/REHBER.md) (TR) for the 2-pass initial `--userland` install, reference boot-args and recovery steps.

## Repository layout

| Path | Contents |
|---|---|
| [`xnu/patches-tulip-adapted/`](xnu/patches-tulip-adapted/) | Active kernel patch series |
| [`shim-tulip/`](shim-tulip/) | Bare-metal loader and `boot.img` packer |
| [`tools/`](tools/) | ADT generation, payload packing, rootfs and debug tools |
| [`userland/`](userland/) | GPU stack (EAGL/Mesa) and LVMetal |
| [`docs/`](docs/) | Hardware notes, plans and write-ups |
| `userland/tulip-ipa` / `tulip-settings` / `tulip-ir` | Wi-Fi `.ipa` + Web/native File Manager (`fs.h`/`FilesVC`) + Messenger, live `kern.tulip.*` cockpit (`2024`), Front White LED & `GPIO 24` IR blaster (`2025`) |
| `tools/mkadt_tulip_mixed.py` | Generates the device tree. The prebuilt result with Bluetooth is `tools/tulip-mixed-gpu-cam-bt.adt` |

The `old-main` branch keeps the original 4K, CPU-rendered port for reference.

## Hardware

| Block | Value |
|---|---|
| SoC | SDM636: 4× Kryo 260 Gold + 4× Kryo 260 Silver |
| RAM | 3 GB |
| Storage | eMMC 5.1 |
| Identity presented to iOS | `iPhone10,3` / `D22AP` |

## Credits and licence

Built on [`zaken9090/ios-lavender`](https://github.com/zaken9090/ios-lavender) (SDM660),
[`MakrSas/ios-topaz`](https://github.com/MakrSas/ios-topaz) and `ios-sweet`;
build tooling from [`blacktop/darwin-xnu-build`](https://github.com/blacktop/darwin-xnu-build).
The kernel is Apple's (APSL). This repository's own files are shared for research and education.
Not affiliated with or endorsed by Apple or Xiaomi.
