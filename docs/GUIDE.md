# ios-tulip — Build, Flash & Setup Guide (EN)

> Branch: **`main`** · Turkish: [REHBER.md](REHBER.md) · Notes: [HANDOFF.md](HANDOFF.md)

## 1. Prerequisites
1. **Stock `boot.img`:** Backup of `tulip` Android `boot` (`shim-tulip/build.py` arg 1).
2. **Firmware (`--fw`):** From MIUI `vendor/firmware`: `a512_zap.mdt`, `a512_zap.b00..b02`, `a530_pm4.fw`, `a530_pfp.fw`, `sns.reg`.
3. **Journaled HFS+ Rootfs (mandatory):** Build iOS 16.7.16 (`20H392`, iPhone X) with `ios-root.yml`, run `sudo python3 tools/sweet-root-fixes.py <mnt>`, convert via `img2simg`, flash to `userdata` (**erases Android**). Never run Linux `fsck.hfsplus`/`rw` on a booted rootfs.
4. **CI:** Build `xnu-tulip-mixed.yml` (`kernel.development.sweet`) and `userland-lavender.yml` (`topaz-userland`).

## 2. Build Boot Image (WSL)
All hardware is active via `2011` defaults (**≤ 35 MB**). First install: pass `--userland` in 2 steps (`ul-p1`: `libOSMesa.8.dylib`, `ul-p2`: rest); daily (~20 MB) omits it:

~~~bash
K=kernel.development.sweet
C="debug=0xc serial=3 keepsyms=1 rd=ufsroot0 ufsrw=1 rootrw=1 wdt=-1 unentitled_ios_sim_launch=1 ignition_level=1 wdt_test=no_user_checkin launchd_unsecure_cache=1 topaz_inject=/usr/lib/libtopaz-inject.dylib,mediaserverd,Preferences,mediaanalysisd,photoanalysisd"
python3 tools/mkpayload_tulip.py "$K" tools/tulip-mixed-gpu-cam-bt.adt /tmp/t.p --fw /mnt/c/vendor-fw --cmdline "$C"
python3 shim-tulip/build.py "$HOME/boot.img" shim-tulip/tools /tmp/t.p
cp -v shim-tulip/out/tulip-boot-16k.img /mnt/c/Users/<USER>/tulip.img
~~~
> Stock clocks: `lv_cpu_max_l=94 lv_silver_lmax=84` · Disk log: `sweetlog=1`

## 3. Flash, Apps & Tips
- **Flash (Fastboot, Vol- + Power):** `fastboot flash boot tulip.img && fastboot reboot` (if fastboot stalls, push in TWRP and `dd if=/tmp/boot.img of=/dev/block/mmcblk0p58 bs=4096`).
- **Instant reboot to fastboot:** Boot image exceeded ABL's **35 MB** limit — split `--userland` (`ul-p1`/`ul-p2`) or omit it for daily boots.
- **Installing apps (`TulipIPA.app`):** Download a decrypted `.ipa` in Safari (or enter a direct URL) → open **TulipIPA** → **Select .ipa File**.
- **Smoothness & battery (iOS Settings):** Use a static photo/solid wallpaper (`PosterBoard`), remove Home/Today widgets (`CalendarWidgetEx` ~13% CPU), disable Siri Suggestions, turn off Background App Refresh, and enable **Reduce Transparency**.

## 4. Recovery `dd`, Rootfs & Logs
- **If fastboot stalls (`AdbWriteEndpointSync failed`):** Boot TWRP/OrangeFox (Vol+ + Power; if frozen, hold Power 15 s, **unplug USB**, enter Recovery, **then** plug USB) and run:
~~~cmd
adb push tulip.img /tmp/boot.img
adb shell "dd if=/tmp/boot.img of=/dev/block/mmcblk0p58 bs=4096 && sync"
adb reboot
~~~
- **Rootfs flash (once; erases Android):** `fastboot flash userdata ios16-root-fixed.simg` (never touch `efs`, `persist`, `modem`).
- **Pull kernel log (`SWEETLOG`, requires `sweetlog=1`):** In TWRP, read the last 16 MB of `/dev/block/bootdevice/by-name/userdata` (`adb exec-out`).
- **CI triggers:** `gh workflow run xnu-tulip-mixed.yml --ref main` and `userland-lavender.yml`.

## 5. Troubleshooting & Reference
| Symptom | Cause | Fix |
|---|---|---|
| Instant fastboot | Image > **35 MB** ABL limit | Split `--userland` (`ul-p1`/`ul-p2`); omit daily (~20 MB) |
| Black Safari | Old `P3` ADT / `MobileGestalt` | Use `tulip-mixed-gpu-cam-bt.adt` + clean rootfs |
| `libOSMesa` crash | Missing `--userland` | Flash `ul-p1` + `ul-p2` once on first install |
| `CMDLINE` cut | `> 588` bytes | Keep `echo -n "$C" \| wc -c` ≤ 588 |
| `adb offline` | USB plugged during iOS | Power off → unplug → Recovery → plug USB |

`tulip` (SDM636 / Adreno 509 / 3 GB) · `boot`: `mmcblk0p58` · `userdata`: `mmcblk0p64` · `TULIP_KA`: `0x48000000`
