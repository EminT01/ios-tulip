# xnu/patches — the patch series

<!-- STATUS-2026-12-21-START -->
> **Güncel Proje Durumu (2026-12-21 — Aktif dal: `tulip-16k-mixed`)**
> - **Çalışanlar (Canlı Doğrulandı):** iOS 16.7.16 (`20H392`, D22AP) 16K Gold + 4K Silver (`TOPAZ_MIXED`); XTRM CPU OC Gold **2.457 GHz** (`2008`, `L=128`) + Silver **2.016 GHz** (`2009`, `L=96/105`); Adreno 509 GPU + A509 ECO fix (`c440c7f`, `430 MHz`, `2dba212` `LVMetal`/Mesa); **Arka (`S5K2L7`) + Ön (`S5K3T1`) Kamera video & fotoğraf çekim/kayıt** (`LVMC0003` boş cache ile beyaz-negatif çözüldü); WCN3990 Wi-Fi; TAS2557 Ses (`audio_ios=1`); Ekran 60Hz + Backlight; Safari; Haptics; Temiz journaled HFS+ (`2007`, `22747 MiB`); Saat UTC+3 `Europe/Istanbul` (`2010` v2).
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->
> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

> - **Derleme / Test Aşamasında:** Temiz `1544`–`1562` (`1545-mixslots` unnest donması yüzünden çıkarıldı, `1551` `mediaserverd` RAM limiti dahil, CI `50786459519` yeşil); `2011-tulip-defaults` (36 altın ayar kernel varsayılanı, `CMDLINE` 552 B → 124 B); `2012-tulip-shot12-vfe1` (gerçek 12 MP `4032x3024` + `0xB0000000` tampon + VFE1 ön/arka GRBG `0x9c`/`0xca`).
> - **Çalışmayan / Eksik / Bilinen Sınırlar:** Bluetooth (`bt=0`, sıradaki hedef `BT-PLAN.md` / `reason=1201`); Kamera NRF/HDR (`LVMetal.cache` yeni `2dba212` `spv2ir3` ile yeniden derlenecek); VFE1 donanım still (`lv_vfe_still=1`, `2012` ile canlı test bekliyor); Portre modu (`1549`–`1560`, öncelik dışı); On-device IPA yükleyici (`/Applications/`, planlandı); ABL 35 MB boot sınırı (`ul-part1` `libOSMesa` 35M + `ul-part2` 20M) ve `CMDLINE <= 589 B`.
<!-- STATUS-2026-12-21-END -->

Everything the port changes in Apple's kernel lives here as ordered `git`-style patches.
CI (`.github/workflows/xnu-tulip.yml`) checks out `apple-oss-distributions/xnu` at
`xnu-8796.141.3`, applies `xnu/patches/NNNN-*.patch` **in filename order**, builds the
`RELEASE ARM64 VINCE` kernel and packs the payloads. Nothing else is needed to reproduce a build.

```
xnu/
  patches/   ~410 files: 0001 ... 0459 (some numbers unused, some .sh stage scripts)
  unused/    patches kept for reference, not applied
```

## How the series is organised

| Range | Origin | What it does |
|---|---|---|
| 0001-0005 | base | new-clang fixes, non-PAC arm64 build, `VINCE` machine config, 4K-page tweaks |
| 0006-0081 | `ios-sweet` (SM7150) | the original port: mock filesystems, AMFI/sandbox/AKS stubs, HFS+ root, console, crash/exec fixes, HID, touch, SMP, first USB gadget and net |
| 0090-0184 | vince (Redmi 5 Plus, SDM625) | 16K VM pages on a 4K-page SoC, eMMC, framebuffer, SMP/cluster bring-up, input, a full WLAN/BT stack experiment, exit/exec fixes |
| 0185-0224 | tulip bring-up | tulip machine, ADT + boot_args (`deviceTreeP` physical, patch 0191), SDHCI v5 driver, first `launchd` |
| 0230-0260 | tulip userland | HFS+ rootfs details, `exec`/`wait4`/reap fixes, memorystatus, quiet logging, HID |
| 0261-0310 | tulip storage | eMMC identify/PIO, then ADMA2 (0299-0310), DDR52 (0344), clocks |
| 0277-0340 | tulip interrupts | GICv3 redistributors, SGI/IPI, timers, per-core state, idle |
| 0345-0381 | tulip gold cluster | the four Kryo 260 cores, 1593 MHz, no-LSE atomics (0357), PPI 30 fix |
| 0324-0431 | tulip display + input | 1080x2280 panel, notch, logical sizes, `fb_threads`, `tulipfb_top`, NVT touch poll thread (0422/0423), keys over PM660 |
| 0410-0415 | tulip RAM | "wide" 2518 MiB layout, ADT holes, loader moves the payload |
| 0413-0426 | tulip battery | synthetic battery, SPMI read (`sweetbattery=0` skips it) |
| 0432-0435 | tulip USB | probe, DWC3 gadget (CDC-ECM + UDP log), QUSB2 PHY power-up, UTMI PIPE clock |
| 0436-0445 | tulip USB diagnostics + touch logs | bus-reset status, PM660L LDO probe (SPMI: absent), SMEM/SMD and GLINK-RPM probes, NVT log/timestamp/stat lines |
| 0442 | tulip touch priority | `touchprio=N` raises the poll thread |
| 0446-0459 | tulip touch speed + log hygiene | `touchi2c`, `touchfingers`, `touchspin`, `touchcpu`, kernel defaults, and the log gate fixes |

Two or more patches can share a number (parallel work from two sessions); the full name sorts them
deterministically.

## Current work: touch speed (0446-0459) and GPU (gpu-test branch)

### Touch: 10 Hz -> 65..129 Hz

The lag was never `fb_threads`: the touch I2C is bit-banged in software and a 50 us half bit made
one 65-byte read take ~90 ms, so the release was seen only every ~83 ms and a tap became a long
press. The series that fixed it:

| Patch | Adds |
|---|---|
| 0443 | `tulipnvtlog=1`: bring the `TULIP NVT` lines back, poll counters |
| 0444 | timestamps on down/up, raw `st` byte |
| 0445 | `TULIP NVT STAT` (polls / failed / gapmax / over50) and `UPRAW` |
| 0446 | the log gate test was inverted; `tt_nvt_on()` says what was meant |
| 0447 | `TULIP NVT RATE`: real change rate in ms/Hz |
| 0448 | `touchi2c=us` half-bit delay (50 -> 6 us: read 2.6 ms) |
| 0449 | `touchfingers=N`: read only the first N slots (26 -> 13 bytes) |
| 0450 | `TULIP NVT TIME` (read duration) and `touchspin=1` (spin while a finger is down) |
| 0451 | `touchcpu=N`: pin the poll thread to a core once all cores are up |
| 0452 | (number used by another session) |
| 0453 | (GPU session) |
| 0454 | the measured values become the kernel defaults |
| 0455 | no `tulipnvtlog=1` -> no `TULIP NVT` lines (the counter started at 0 against a 0x40000000 limit) |
| 0456 | `tt_nvt_on()` becomes `limit != 0` (STAT/TIME kept printing) |
| 0457 | `tulipfbtime=1`: `TULIP FB TIME: ticks N shown M -> F fps` |
| 0458 | NVT printf's no longer force `sweet_console_muted = 0` over the UI |
| 0459 | no `sweetlog=1` -> `tulip_log_append()` returns at once (no 4 MiB ring, no eMMC flush) |

Measured (log449-451 + on-screen log): read 791 us, 65..82 Hz at a 30 Hz screen, `failed 0` everywhere.

**Do not pin the poll thread.** 0451's `touchcpu=N` calls `thread_bind()` + `thread_block()`; when
the target core is not up the thread stays blocked and the touch screen dies. That race is why 49/50 Hz
looked broken - the same image worked on one boot and not the next. `touchspin=1` is similar: it holds
a core busy and races the renderer. The working profile is `sweetfb_hz=60 fb_threads=6` with neither.

### GPU

The Adreno 509 bring-up lives on the **`gpu-test` branch only** (`tulipgpu=1..6`, patches there),
driven from Gemini's session. `main` stays CPU-rendered.

## USB (0432-0459, still open)

| Patch | Adds |
|---|---|
| 0432 | read-only probe (`tulipusb=1\|2`) of controller, GCC clocks and PHY; non-VINCE stub |
| 0433 | `tulip_usbd.c`: DWC3 device-mode gadget, CDC-ECM `ue0` (192.168.7.2), kernel log over UDP to 192.168.7.1:5140; off unless `tulipusbd=1\|2` |
| 0434 | `tulip_qusb2_up()`: ABL leaves the HS PHY powered down (`POWERDOWN 0x23`); clearing it makes the PLL lock |
| 0435 | `tulip_usb_utmi_clk()`: select UTMI as PIPE clock via QSCRATCH `GENERAL_CFG`, as `dwc3-qcom` does |
| 0439 | re-arm ep0 SETUP after a bus reset |
| 0440 | `tulipusbpmic=1`: PM660L LDO probe. The LDOs are **not** in the SPMI arbiter table (`no APID`) - they are RPM-owned |
| 0441/0443(usb) | `tulipusbrpm=1\|2`: SMEM / SMD / GLINK-RPM message-RAM probes; SDM660 has no SMD `rpm_requests`, GLINK table is found |

State: PHY locks, DWC3 answers, ep0 SETUP is armed, host bus reset arrives and `conn` becomes 1,
but no CONNECTDONE and Windows never enumerates the device. Suspicion: the D+/D- supply
(PM660L L7, ~3.1 V) is off and only reachable through RPM. Untested.

Test: boot with `tulipusbd=2 tulipusbq=1`, look for `TULIP USB: running` and `conn 1`.

## Writing a patch (rules learned the hard way)

1. Generate it against the tree *after* all earlier patches, with `diff -U3` / `git diff` and at least
   **3 lines of exact context** on each side. `git apply` is strict.
2. **Never use `diff -U0`.** Without context a hunk only matches line numbers; a patch that applies
   cleanly in CI can land inside another function (0257 broke exactly like that). If several patches
   touch one file, generate each against the tree with the previous ones already applied.
3. Avoid editing `bsd/conf/files` and similar shared lists: their context differs between trees.
   New `.c` files are `#include`d from `tulip_sdhci.c` instead (as 0432/0433 do).
4. Symbol visibility: the BSD layer cannot see some `kern/sched.h` constants (`BASEPRI_*` are behind
   `MACH_KERNEL_PRIVATE`). 0442 failed a full CI build for exactly this - use literals or check the
   header on the real tree first.
5. Test locally with `patch -p1 --forward --dry-run`, then the real apply, then `git apply --check` on
   a clean xnu checkout, then push; CI is the real test. Grep the result - exit code 0 alone is not
   proof the hunk landed where you meant.
6. Number new patches above the current highest. Never renumber merged ones.
7. Two runs per push (push + manual dispatch) can cancel each other; a GitHub 502 can fail a build
   without any code problem. Re-run before debugging.
8. Check `git branch --show-current` before every push. A local checkout has drifted to `gpu-test`
   twice and pushed touch work to the wrong branch.

## Boot-args added by the series

`cpus`, `tulipcpu`, `sweetbattery`, `fb_threads`, `sweetfb_hz`, `touchpoll`, `touchi2c`, `touchfingers`,
`touchprio`, `touchcpu`, `touchspin`, `tulipnvtlog`, `tulipfbtime`, `sweetfb_noconsole`, `tulipfb_top`,
`tulipfb_scale`, `tulipfb_xr`, `tulipfb_w/h`, `vincefb_fill`, `emmcprobe`, `sdcclk`, `noreset`,
`sweetlog`, `sweetvolhome`, `tulipusb`, `tulipusbd`, `tulipusbq`, `tulipusbpmic`, `tulipusbrpm`,
`tulipgpu` (gpu-test). See the top-level README for what each does.
