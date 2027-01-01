iOS 16.7.16 (`20H392`) on Xiaomi Redmi Note 6 Pro (`tulip`, SDM636). Built by CI from `main` (patch series through `2048`; kernel built at `3d49e7c`, later commits are docs only).

**Highlights since `v1.0-bt`**
- **Power & standby:** PSCI 1.0 `0x22` retention idle (`2033`), PSCI Phase 2 `CPU_OFF/ON` for Gold/Silver 1-3 (8 to 2 cores, `2047`), governor hold (`2045`), CPU max undervolt (`2043`), idle daemon trim (`2017`), background app keepalive against `0xDEAD10CC` (`2048`).
- **Charging:** PM660 9V QC 3.0 fast charge, 2.5 A FCC / 2 A ICL (`2031`).
- **Display & GPU:** 60 FPS direct scanout with a 828x1792 GPU pool and MDP5 QSEED3 (`2036`), 4-step GPU governor 150/200/300/430 MHz (`2039`), `-100 mV` CX undervolt (`lv_gfx_lvl=0x100`).
- **Storage:** eMMC HS400 + Enhanced Strobe (`2040`/`2041`), live eMMC info (`2034`), optional HW write cache (`2035`, off by default).
- **USB:** cold-boot WinUSB at 480 Mbps (`2044`), `VID_1209&PID_0006`, works with `lvfs.py` and `usblog.py`.
- **Connectivity:** Wi-Fi reboot fix (`2042`), Turkcell LTE registration and IPA BAM bring-up (`2027`, `2046`, **experimental**, end-to-end data not yet verified).
- **Apps & services:** `TulipSettings` live cockpit (`2024`), Location Services and Date/Time (`2020`), on-device Weather and App Store catalog (`2022`), front LED and IR blaster (`2025`).
- **Opt-in overclocking (`2028`, default OFF, `lv_max_oc=1`):** 145 Hz touch, 900 kHz I2C, DDR/NoC, 512 KiB eMMC, 480 MHz camera/JPEG/Venus. GPU above 430 MHz and 70 Hz display stay disabled: see `docs/GPU-OC-POSTMORTEM.md`.

**Assets** (everything except your device's vendor firmware and the IPSW rootfs)
- `kernel.development.sweet`: XNU 8796.141.3, DEVELOPMENT, `TOPAZ_MIXED` (16K Gold + 4K Silver)
- `tulip-mixed-gpu-cam-bt.adt`: device tree (Bluetooth, camera, Adreno 509, `sRGB`)
- `topaz-userland.zip`: Mesa, `libtopaz-gl`, `backboardd`, `LVMetal` and friends
- `tulip-ipa.zip`: `TulipIPA` on-device `.ipa` installer
- `TulipSettings.ipa`: live `kern.tulip.*` control app
- `SHA256SUMS`

No pre-packed `boot.img` or `ios16-root.simg` is distributed (proprietary Qualcomm firmware / Apple binaries):
1. Build the rootfs locally: `bash tools/build-ios-root-local.sh` (see README quick start).
2. Pack and flash `boot.img` following [GUIDE.md](https://github.com/EminT01/ios-tulip/blob/main/docs/GUIDE.md) (EN) or [REHBER.md](https://github.com/EminT01/ios-tulip/blob/main/docs/REHBER.md) (TR).

> [!WARNING]
> Flashing the rootfs erases Android `userdata`. The CPU is overclocked by default (2.457 / 2.016 GHz); for stock clocks append `lv_cpu_max_l=94 lv_silver_lmax=84`. Code-signing is relaxed: do not enter sensitive passwords or install untrusted IPAs.

**Known limits:** Portrait mode renderer needs an A509 `LVMetal.cache`; no hardware S3 suspend; USB `lockdownd`, App Store downloads and cellular voice calls are blocked by FairPlay / baseband activation.
