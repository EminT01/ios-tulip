# ios-tulip — Build, Flash & Setup Guide (EN)

> Current status: [README → Status](../README.md#status) · Turkish guide: [REHBER.md](REHBER.md) · Engineering notes: [HANDOFF.md](HANDOFF.md) · Patch rules: [xnu/README.md](../xnu/README.md)
>
> Active branch: **`main`** (16K Gold + 4K Silver, Adreno 509 GPU, Wi-Fi, Bluetooth, Camera, Audio, 3.5 mm jack, Haptics, Safari).
> Legacy 4K `VINCE` branch (**`old-main`**) is preserved untouched for historical reference.

---

## 0. From-Scratch Prerequisites

1. **Stock Android `boot.img`:** Pull a backup of your device's stock Android `boot` partition (`/dev/block/mmcblk0p58`; `shim-tulip/build.py` requires it as its first argument).
2. **Vendor firmware (`--fw` directory):** Copy these 7 files into a local folder (e.g. `/mnt/c/vendor-fw`):
   - From MIUI `vendor/firmware` (or `/vendor/firmware` on the phone): `a512_zap.mdt`, `a512_zap.b00`, `a512_zap.b01`, `a512_zap.b02`, `a530_pm4.fw`, `a530_pfp.fw`.
   - Sensor registry `sns.reg`: pull `/mnt/vendor/persist/sensors/sns.reg` (or `/persist/sensors/sns.reg`) from the phone, **or** generate a clean calibrated registry with `python3 tools/mksnsreg.py /mnt/c/vendor-fw/sns.reg`.
   *(Wi-Fi, modem, and Bluetooth firmware are read directly by XNU from the device's `modem` and `bluetooth` partitions.)*
3. **Journaled HFS+ Rootfs (mandatory, one-Command local build):**
   Run `tools/build-ios-root-local.sh` on WSL / Linux (~60 GB free disk space, `sudo` required). It automatically installs dependencies (`apfs-fuse`, `hfsprogs`, `img2simg`), downloads the official iPhone X iOS 16.7.16 (`20H392`) IPSW (or pass `IPSW=/path/to/file.ipsw`), strips IM4P wrappers, runs `mkiosroot.sh` + `sweet-root-tweaks.py` + `sweet-root-fixes.py`, removes live-root `fsck` deadlocks, and outputs `~/iosroot-build/ios16-root.simg`:
   ```bash
   # Pass NO_LOCALE=1 NO_TZ=1 for English default locale (omit for Turkish / Europe/Istanbul)
   NO_LOCALE=1 NO_TZ=1 bash tools/build-ios-root-local.sh ~/iosroot-build
   ```
   Flash `ios16-root.simg` once to `userdata` (**erases Android data**; see Section 3).
4. **Kernel & Userland Binaries:** Download `kernel.development.sweet`, `tulip-mixed-gpu-cam-bt.adt`, `topaz-userland.zip`, and `tulip-ipa.zip` directly from the [latest GitHub Release](https://github.com/EminT01/ios-tulip/releases/latest) — or fork this repo and run GitHub Actions (`xnu-tulip-mixed.yml`, `userland-lavender.yml`, `tulip-ipa.yml`).

---

## 1. Build the Boot Image (WSL / Linux)

All hardware defaults are compiled into the kernel via `2011-tulip-defaults.patch` (8 cores, GPU 430 MHz, 60 Hz, Wi-Fi, Bluetooth, audio, 3.5 mm jack, cameras, haptics, 300 MHz + uV screen-off).

- **Boot image size MUST be ≤ 35 MB.** If it exceeds 35 MB, the ABL bootloader will immediately bounce back to fastboot.
- **`CMDLINE` MUST be ≤ 588 bytes** (`mkpayload_tulip.py` appends ` lv_fwpa=0x42840000`, total limit 607 bytes).
- **First-time install (`--userland` in 2 passes):** Packing `kernel` + `libOSMesa.8.dylib` (17 MB) + all other userland binaries together exceeds 35 MB. On a fresh rootfs, prepare `/tmp/ul-p1` and `/tmp/ul-p2` from `topaz-userland.zip` + `tulip-ipa.zip` and boot each once:
  ```bash
  mkdir -p /tmp/ul-p1 /tmp/ul-p2
  unzip -j topaz-userland.zip libOSMesa.8.dylib -d /tmp/ul-p1
  unzip -j topaz-userland.zip -x libOSMesa.8.dylib -d /tmp/ul-p2
  unzip -j tulip-ipa.zip TulipIPA TulipIPA.plist -d /tmp/ul-p2
  printf 'LVMC0003\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0' > /tmp/ul-p2/LVMetal.cache
  ```
  1. Build with `--userland /tmp/ul-p1` appended to `mkpayload_tulip.py`, flash `boot`, and boot once so XNU writes `libOSMesa.8.dylib` to `/usr/lib`.
  2. Build with `--userland /tmp/ul-p2` appended to `mkpayload_tulip.py`, flash `boot`, and boot once so XNU installs `LVMetal`, `backboardd`, `libtopaz-*.dylib`, `liblv-camui.dylib`, `LVMetal.cache`, and `TulipIPA.app`.
  3. Afterward, use the daily image below **without `--userland`** (~20 MB).

```bash
cd ~/ios-tulip
K=/path/to/kernel.development.sweet
C="debug=0xc serial=3 keepsyms=1 rd=ufsroot0 ufsrw=1 rootrw=1 wdt=-1 unentitled_ios_sim_launch=1 ignition_level=1 wdt_test=no_user_checkin launchd_unsecure_cache=1 topaz_inject=/usr/lib/libtopaz-inject.dylib,mediaserverd,Preferences,mediaanalysisd,photoanalysisd"

echo -n "$C" | wc -c   # must be <= 588

python3 tools/mkpayload_tulip.py "$K" tools/tulip-mixed-gpu-cam-bt.adt /tmp/tulip.payload \
  --fw /mnt/c/vendor-fw --cmdline "$C"
TULIP_KA=0x48000000 python3 shim-tulip/build.py "$HOME/boot.img" shim-tulip/tools /tmp/tulip.payload
cp -v shim-tulip/out/tulip-boot-16k.img /mnt/c/Users/<USER>/tulip.img
ls -lh /mnt/c/Users/<USER>/tulip.img
```

> - **Stock SDM636 clocks (disable default OC):** Append `lv_cpu_max_l=94 lv_silver_lmax=84` to `C`.
> - **Enable disk kernel log (`SWEETLOG`):** Append `sweetlog=1` to `C` (disabled by default via `1602-nodisklog`).
> - **Rebuilding the ADT (optional):** Extract `DeviceTree.d22ap.im4p` from the iPhone X 16.7.16 IPSW as `d22ap.adt` and run `D22AP_ADT=~/d22ap.adt python3 tools/mkadt_tulip.py tulip.adt --xr`.

---

## 2. Flashing (Windows CMD)

With the phone in **fastboot** mode (**Volume Down + Power**):

```cmd
C:\platform-tools\fastboot.exe flash boot C:\Users\<USER>\tulip.img
C:\platform-tools\fastboot.exe reboot
```

### If fastboot stalls (`AdbWriteEndpointSync failed`) — Recovery + `dd`

```cmd
C:\platform-tools\adb.exe push C:\Users\<USER>\tulip.img /tmp/boot.img
C:\platform-tools\adb.exe shell "md5sum /tmp/boot.img"
C:\platform-tools\adb.exe shell "dd if=/tmp/boot.img of=/dev/block/mmcblk0p58 bs=4096"
C:\platform-tools\adb.exe shell sync
C:\platform-tools\adb.exe reboot
```

### If fastboot is completely unresponsive
1. Hold **Power** for 15 seconds to force power off.
2. **Unplug** the USB cable.
3. Boot into Recovery (TWRP / OrangeFox) with **Volume Up + Power**.
4. Plug the USB cable back in **after** Recovery loads, then use the `dd` method above.

---

## 3. Flashing / Resetting the Rootfs (One-Time)

Flash `ios16-root.simg` (produced by `tools/build-ios-root-local.sh`) once to `userdata` (**erases Android `userdata`**; never touch `efs`, `persist`, or `modem`):

```cmd
C:\platform-tools\fastboot.exe flash userdata C:\Users\<USER>\ios16-root.simg
```

> **Journaled HFS+ is mandatory:** The rootfs must be journaled HFS+ (`2007-tulip-hfs-safe` + `lv_hfs_grow=1` runs with 0 errors). **Never** run Linux `fsck.hfsplus` or `mount -o rw,force` on an HFS+ volume that has already been booted by iOS.
>
> **Safari / `MobileGestalt` note:** Booting with an old `P3` ADT caches `P3` in `com.apple.MobileGestalt.plist` and causes a black Safari page area. Always use `tools/tulip-mixed-gpu-cam-bt.adt` (`sRGB`) on a clean rootfs (or delete `com.apple.MobileGestalt.plist`).

---

## 4. Pulling Kernel Logs (`SWEETLOG`) in Recovery

Boot once with `sweetlog=1` in `CMDLINE`, then enter TWRP / OrangeFox and pull the last 16 MB of `userdata` from WSL:

```bash
/mnt/c/platform-tools/adb.exe exec-out 'P=/dev/block/bootdevice/by-name/userdata; S=$(blockdev --getsize64 "$P"); dd if="$P" bs=1048576 skip=$((S/1048576 - 16)) 2>/dev/null' > /tmp/sl.bin
```

---

## 5. GitHub Actions Builds (WSL)

```bash
gh workflow run xnu-tulip-mixed.yml -R EminT01/ios-tulip --ref main
gh workflow run userland-lavender.yml -R EminT01/ios-tulip --ref main
gh run list -R EminT01/ios-tulip -L 5
```

---

## 6. Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Instant reboot back to fastboot | Boot image exceeds ABL **35 MB** limit (kernel + `libOSMesa` in one image) | Install `--userland` in 2 passes (`ul-p1` / `ul-p2`); omit `--userland` for daily boots (~20 MB) |
| Black Safari web content | Old `P3` ADT or stale `MobileGestalt` cache | Use `tools/tulip-mixed-gpu-cam-bt.adt` (`sRGB`) + clean rootfs (or remove `com.apple.MobileGestalt.plist`) |
| `libOSMesa.8.dylib` dyld crash at boot | Missing `--userland` on first install | Flash `ul-p1` + `ul-p2` once before switching to daily images |
| `CMDLINE` error / truncated boot-args | `CMDLINE > 588` bytes | Check `echo -n "$C" \| wc -c` and keep ≤ 588 bytes |
| `adb offline` or empty `adb devices` | USB stayed plugged in during iOS | Power off → unplug USB → boot Recovery → plug USB |
| `AdbWriteEndpointSync failed` | Hung fastboot session | Run `fastboot reboot-bootloader` or use Recovery + `dd` |
| HFS+ mount failure in Recovery | Recovery lacks HFS+ driver | Only edit a fresh pre-boot image on Linux; never run Linux `fsck.hfsplus`/`rw` on a booted iOS volume |

---

## 7. Device Reference

| Component | Value |
|---|---|
| Device / SoC | Xiaomi Redmi Note 6 Pro (`tulip`), Qualcomm SDM636, Adreno 509, 3 GB RAM |
| `boot` partition | `/dev/block/mmcblk0p58` |
| `userdata` partition | `/dev/block/mmcblk0p64` |
| Kernel log (`SWEETLOG`) | Last 16 MB of `userdata` (opt-in `sweetlog=1`) |
| `TULIP_KA` | `0x48000000` |

---

## 8. Recommended iOS Settings for Smoothness & Battery

Applying these settings after first boot significantly improves UI responsiveness and screen-on battery life on SDM636 + 3 GB RAM:

- **Wallpaper:** Use a **static photo or solid color** instead of Astronomy / Weather / live wallpapers (reduces `PosterBoard` load).
- **Widgets:** Remove Calendar, Weather, and Siri widgets from the Home Screen and Today View (`CalendarWidgetEx` alone can consume ~13% CPU).
- **Siri & Search:** Disable all **Suggestions** toggles under `Settings → Siri & Search`.
- **Accessibility:** Enable **Reduce Transparency** (cuts GPU blur overhead) and optionally **Reduce Motion**.
- **Background activity:** Set `Settings → General → Background App Refresh` to **Off**.

---

## 9. Installing Apps (`TulipIPA.app`)

1. Download a **decrypted** `.ipa` file in Safari (or copy a direct `https://.../app.ipa` URL).
2. Open **TulipIPA** on the Home Screen and tap **Select .ipa File** (it automatically scans Downloads/Documents and also supports direct URL downloads).
3. The app is extracted to `/private/var/mobile/Applications/` and registered on SpringBoard automatically.
