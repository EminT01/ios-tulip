# xnu/patches — the patch series

Everything the port changes in Apple's kernel lives here as ordered `git`-style patches.
CI (`.github/workflows/xnu-tulip.yml`) checks out `apple-oss-distributions/xnu` at
`xnu-8796.141.3`, applies `xnu/patches/NNNN-*.patch` **in filename order**, builds the
`RELEASE ARM64 VINCE` kernel and packs the payloads. Nothing else is needed to reproduce a build.

```
xnu/
  patches/   395 files: 0001 ... 0435 (some numbers unused, some .sh stage scripts)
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

Two or more patches can share a number (parallel work from two sessions); the full name sorts them
deterministically.

## Current work: USB (0432-0435)

| Patch | Adds |
|---|---|
| 0432 | read-only probe (`tulipusb=1\|2`) of controller, GCC clocks and PHY; non-VINCE stub |
| 0433 | `tulip_usbd.c`: DWC3 device-mode gadget, CDC-ECM `ue0` (192.168.7.2), kernel log over UDP to 192.168.7.1:5140; off unless `tulipusbd=1\|2` |
| 0434 | `tulip_qusb2_up()`: ABL leaves the HS PHY powered down (`POWERDOWN 0x23`); clearing it makes the PLL lock |
| 0435 | `tulip_usb_utmi_clk()`: select UTMI as PIPE clock via QSCRATCH `GENERAL_CFG`, as `dwc3-qcom` does. Untested; ep0 `SET_EP_CONFIG` was timing out before this |

Test: boot with `tulipusbd=2`, look for `QSCRATCH GENERAL_CFG before/after`, no `ep0 cmd 0x1 timeout`,
and `TULIP USB: running`. Windows has no ECM driver: use `usbipd-win` into WSL (`cdc_ether`) or a Linux host,
then `nc -ukl 5140`.

## Writing a patch (rules learned the hard way)

1. Generate it against the tree *after* all earlier patches, with `diff -u` / `git diff` and at least
   **3 lines of exact context** on each side. `git apply` is strict.
2. Avoid editing `bsd/conf/files` and similar shared lists: their context differs between trees.
   New `.c` files are `#include`d from `tulip_sdhci.c` instead (as 0432/0433 do).
3. For a new file, every added line needs its `+` prefix and the `@@ -0,0 +1,N @@` count must equal the
   number of lines. Recount after any edit.
4. Test locally with `git apply --check` on a clean xnu checkout, then push; CI is the real test.
5. Number new patches above the current highest. Never renumber merged ones.
6. Two runs per push (push + manual dispatch) can cancel each other; a GitHub 502 can fail a build
   without any code problem. Re-run before debugging.

## Boot-args added by the series

`cpus`, `tulipcpu`, `sweetbattery`, `fb_threads`, `touchpoll`, `tulipfb_top`, `tulipfb_scale`,
`tulipfb_xr`, `tulipfb_w/h`, `vincefb_fill`, `emmcprobe`, `sdcclk`, `noreset`, `tulipusb`,
`tulipusbd`, `tulipusblog`. See the top-level README for what each does.
