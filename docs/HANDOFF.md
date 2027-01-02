# ios-tulip — Engineering Handoff Notes

> Current status: [README → Status](../README.md#status) · English Guide: [GUIDE.md](GUIDE.md) · Turkish Guide: [REHBER.md](REHBER.md) · Last updated: 2027-01-01

## Project & Branches
Native **iOS 16.7.16 (`20H392`, iPhone X `D22AP`)** running directly on Xiaomi Redmi Note 6 Pro (`tulip`, Qualcomm SDM636, Adreno 509, 3 GB RAM).

- **`main` (active branch):** `ios-lavender`-based 16K Gold + 4K Silver (`TOPAZ_MIXED=1`, `MACHINE_CONFIG=SWEET`), Adreno 509 GPU, front/rear/depth camera, Bluetooth A2DP, Wi-Fi, audio, 3.5 mm jack auto-detect, haptics, and 300 MHz + uV standby.
- **`old-main` (legacy 4K `VINCE` — DO NOT TOUCH):** Preserved untouched as a reference/keepsake of the first working CPU-rendered port.

## Current Status (`main`)
- **CPU & Power:** 4× Gold (16K, 0.3–2.457 GHz) + 4× Silver (4K, 0.3–2.016 GHz); screen-off 8-core 300 MHz (`GPLL0 ÷ 2`, both CPU PLLs off) + Stage 2 uV (`2018`/`2019`), gradual governor, kernel-only thermal (`lv_therm_ios=0`), idle `SIGSTOP` (`2012`/`2017`) → **`76 mA` standby (`sweetlog=1`, ~65–70 mA daily)** & **`296.6 mA` (`1.12 W`) active**.
- **GPU & Display:** Adreno 509 @ 430 MHz (`LVMetal` + Mesa), 60 Hz `@2x` (`828×1792`), WLED backlight, panel sleep/wake, haptics, and working Safari (`sRGB` ADT; see [SAFARI-BLACK-SCREEN-FIX.md](SAFARI-BLACK-SCREEN-FIX.md)).
- **Camera, Audio & Comms:** Front (`S5K3T1`) + rear (`S5K2L7` AF+CCM) + rear depth (`S5K5E8`), dark-room `lumaboost`, Wi-Fi, Bluetooth A2DP (`2015`), TAS2557 amp, 3.5 mm jack auto-detect (`1277`), `TulipIPA.app` (`2013`), iOS Power Off / Restart (`1609`).
- **Open Items:**
  - Portrait mode renderer needs an Adreno 509 `LVMetal.cache` (daily builds keep a 24-byte empty `LVMC0003` cache).
  - No hardware S3 suspend (current ~81.8 mA avg / 73 mA min floor is achieved with 8-core 300 MHz + uV + PLLs off).
  - USB `lockdownd` (port 62078), App Store GET installs (catalog/search live), and cellular voice calls are blocked by `fairplayd.H2` DRM / Apple baseband activation tickets.

---

## Milestone Log

### 2026-12-19 — Userdata / HFS+ Fixed & Upstream `1514`–`1543` Sync
- **Userdata / HFS+ (0 errors):** Journaled `ios16-root-journaled.simg` + `2007-tulip-hfs-safe.patch` (16 MiB log ring reserve + 15 s `TULIP SYNC`) + `lv_hfs_grow=1` → `iOSRoot 22747 MiB` (~8.5 GB free, `device 22763 MiB`), `hfs_mark_inconsistent = 0`.
- **Kernel `1514`–`1543` (`50525660362`):** CPP (`cpp_firmware_v1_12_0.fw`), HDR (`1517`), 10-bit VFE0/AE (`1535`/`1536`), color matrix (`1542`, `GRBG` preserved, `1523` `cam_lib_name`), lock fixes (`1524`/`1540`), `lv_panel_sleep=1`.
- **Userland (`50526111044`):** Updated `libOSMesa` (`ul-part1`) + `LVMetal` (`ul-part2`, `lv_tg4_nudge`, 6/6 NRF cache) + `tools/irfix.py` + `BOOT-ARGS.md` (486 args).

### 2026-12-20 — Extreme CPU OC (2.457 / 2.016 GHz) & Camera
- **Gold 2.457 GHz (`2008`, CI `50548701128`):** `L=128`, `1028 mV apc acc 3`, `CV_TOP_MV=1080`, `ta_cost[]+=131`. Live verified: `487 s` @ `2457 MHz`, max `68–75 °C`, 0 crashes (`LVF downs: 237`).
- **Silver 2.016 GHz (`2009`, CI `50667997451`):** `L=96/105` (`1843/2016 MHz`), `960/1028 mV`, APM (`+0x04/+0x0c`) + `pwrcl` mem-acc (`0x179d1360/1364`). Live verified: `430 s` @ `2016 MHz 100%`, `1028 mV apc acc 3`, 0 crashes (`LVS downs: 73`).
- **Stability:** `lv_stall=0`, `lv_therm_ios=0`, GPU `lv_gpu_hi=430` (`rec 0/0`), HFS+ clean (`22.7 GB`, 0 corruption).
- **Camera:** `lv_vfe_still=0` (prevents shutter freeze), `tulip-mixed-gpu-cam.adt` (`/arm-io/isp` + `/product/camera`) restores Camera icon & Settings; rear + front video verified.

### 2026-12-21 — Timezone (UTC+3), Userland `2dba212` + A509 ECO & XNU `1544`–`1562`
- **Timezone (`2010`, CI `50765149966`):** `sweet_unlink` + `sweet_symlink` points `/private/var/db/timezone/localtime` → `/var/db/timezone/zoneinfo/Europe/Istanbul` (UTC+3 verified on device).
- **Userland (`aa64242`/`c440c7f`, CI `50777572066`):** `ios-lavender` `2dba212` `LVMetal` + `Mesa a5xx` + `freedreno-a5xx-eco.patch` Adreno 509 fix (`ul-part1` `libOSMesa` 35M + `ul-part2` `LVMetal` 21M).
- **XNU (`50778348727`):** `1544`, `1546`–`1548`, `1551` (`mediaserverd` RAM limit), `1556`, `1558`, `1561`, `1562` (`1545-lavender-mixslots` initially dropped due to `lv_mix_slots=65536` `unnest` hang, re-synced on 2026-12-22).
- **Camera Photo Color Fixed:** Old `spv2ir3` NRF `LVMetal.cache` inverted luma to white-negative; switching to a 24-byte empty `LVMC0003` cache restored normal front + rear photos and videos saved to Photos (`lv_vfe_still=0`).
- **Docs & Logs:** `BOOT-ARGS.md` (515 args); `SWEETLOG` active bytes at `d[off+4096 : off+4096+wpos]`.

### 2026-12-22 — `TulipIPA.app`, Lavender `1563`–`1590` Sync & Migration Fix
- **On-Device IPA Installer (`2013-tulip-ipa-installer.patch` + `userland/tulip-ipa/`):** Bundles `/Applications/TulipIPA.app` with `backboardd` auto-registration (`LSApplicationWorkspace registerApplicationDictionary:`). Extracts decrypted `.ipa` files to `/private/var/mobile/Applications/`, strips `embedded.mobileprovision`, registers as `System`. Verified on device with `iSH.ipa` and TikTok launching cleanly from SpringBoard.
- **UI & Power (`1563`–`1571`):** Restored `images[2048]` + `patch_tcflush.py`; added `1563-vbatguard`, `1566-ispblack`, `1571-rdiscan`; enabled haptics (`lv_hap_cfg=1 lv_hap_hold_ms=5 lv_hap_level=500`) and standby defaults (`lv_sleep=1`, `lv_sns_lphz=1`, `lv_panel_sleep=3`, `lv_ddr_off_khz=200000`, `lv_gpu_off=3`).
- **Full Sync (`e18f2e0`/`ebaa818`) & Migration Fix:** Synced `1545`, `1576`, `1579`, `1582`, `1583`, `1585`, `1586`, `1589`, `1590`; removed legacy VRAM-limiting `2012` (+32 MB GPU VRAM); `2014-tulip-migration-fix` (`tulip_fix_mig=1`) verified to clear Data Migration loop.
- **Userland (`5dde89d`):** Async `LVMetal` (`340K`) + stripped `libOSMesa.8.dylib` (`17M`) verified with 24 B empty `LVMetal.cache`.

### 2026-12-22 — Milestone: Bluetooth + A2DP Audio Verified
- **Hardware:** WCN3990 over BLSP2 UART1 at 3.2 Mbit/s (`crbtfw21` + `crnv21` from `bluetooth` partition, real MAC from modem NV 447).
- **Fix:** `tools/tulip-mixed-gpu-cam-bt.adt` (`/arm-io/uart1/bluetooth`) + `2015-tulip-bt-env.patch` (`BT_HCI_TRANSPORT=H4BC:POSIX:com.apple.uart.bluetooth,3000000` injected in `exec_inject_env`, no `launchd.plist` edit).
- **Verified on device:** Settings Bluetooth ON, paired speaker, A2DP music playback works cleanly.
- **Defaults (`2011`):** Made `bt=1` and `lv_pool_keep_mb=48` (prevents video `copy way` fallback) permanent kernel defaults.

### 2026-12-23 — Full Sync (`1591`–`1594`, `lvcamui`), AKS Quiet & Panel Sleep
- **XNU (`51391234617`):** `1591`–`1594`, `2016-tulip-aks-quiet`; `2011` defaults updated with `lv_therm_ios=1`, `lv_panel_sleep=3`. CI switched to `macos-15-intel` + `--force-bottle`.
- **Userland (`51379475339`):** `LVMetal` (`a4d4293`+`393f777`), `liblv-camui.dylib`, `libOSMesa` (17M), 24 B `LVMetal.cache`.
- **Verified:** 0 panics, 3/3 panel sleep/wake cycles, AKS `0x0` log spam eliminated, GPU pool avg 59.8 MB, camera mode dial working.

### 2026-12-24 — Dual Rear (`S5K5E8`), `LVMetal` Default, 3.5 mm Jack & `1598`–`1605` Sync
- **`2011` (`8e81a4a`):** Added `lv_metal_plugin=LVMetal` + `,assetsd` (fixes Photo `mediaserverd` `sig 11`).
- **Dual Rear (`1549`+`1550`–`1572`):** `S5K5E8` `1296×972` @ 30.1 fps + depth map verified (`lv_cam_tele=1`; default `0` since Portrait requires 179 `LVMetal.cache` shaders).
- **`1581` `camhot` (`8e81a4a`):** `tulip` `S5K3T1` `0x2d` + `mclk0`/`mclk1` + `30/60/120` fps; fast rear↔front hot-switch (`lv_cam_hot=1`) verified.
- **3.5 mm Headphone Jack (`1277`, `e2ab22f`):** `jk_poll()` checks `0xF159 & 0x10` switch level + `0xF010 & 0xC0` (`ins_rem_det`/`mbhc_int`). Live plug/unplug switches Speaker ↔ Wired Headphones (`INT0_MI2S_RX` + PM660L HPH).
- **Upstream `1598`–`1605` (`51458322953`):** Synced `1598-cmdquiet`, `1599-afkeep`, `1600-vfring`, `1601-showdone`, `1602-nodisklog` (opt-in `sweetlog=1` protects HFS+ root tail), `1603-shotarm`, `1604-aftap`, `1605-vfskip`.

### 2026-12-24 — Milestone: 300 MHz + uV + Gradual Governor (`2012`/`2017`/`2018`) & Upstream `1606`–`1609`
- **Power & Governor (`2012`, `2017`, `2018`):**
  - `2012-tulip-screen-off-cpu-cap`: Exports `lv_gpu_scr_off` from `TopazRpm.cpp`; caps Gold + Silver while display is off (`lv_cpu_off_cap=1`).
  - `2017-tulip-stop-aggregated`: One-shot `SIGSTOP` per PID for `aggregated`, `vmd`, `accessoryupdater`, and `ReportCrash` (`lv_stop_agg=1`), eliminating 57.1% idle CPU burn (all four verified 0% in `LVP`).
  - `2018-tulip-300mhz-uv-gradual`: Screen-off 8-core 300 MHz (`GPLL0 ÷ 2`, both CPU PLLs powered off, `lv_off_l=16`) + uV (Gold `700 mV` / Silver `640 mV`) + gradual +1-step governor (`lv_gradual=1`, touch boost capped at `1747 / 1401 MHz`).
- **Upstream Sync (`475df28`):** XNU `1606-afgain`, `1607-darkfadepar`, `1608-snsrail` (PM660L L3 3.0 V), `1609-haltrestart` (iOS Power Off / Restart reaches PMIC); userland `libtopaz-gl.dylib` (`51575697741`: `patch_packedlazy`, `patch_scanfirst`, `patch_lumaboost`; 24 B `LVMetal.cache` untouched).
- **Verified on battery (`boot-tulip-gov-1609.img`, ~20M):** Steady screen-off **`90.7 mA` avg (min `80 mA`, ~44 h on 4000 mAh)** vs ~143–150 mA baseline; Gold 94.6% & Silver 78.5% in 300–1401 MHz (2457 MHz only 2.4%); GPU 299–374 MHz avg 5.3% (`rec: 0`), 60 Hz VSync (`33.4` avg / `222` peak `sub/s`), thermals 33–66 °C, 0 panics.

### 2026-12-24 — Milestone: Stage 2 uV (`2019`) & Kernel-Only Thermal (`lv_therm_ios=0`)
- **Kernel-Only Thermal (`2011`: `lv_therm_ios=0`):** iOS `thermalmonitord` (D22AP) enforced mismatched 441/1500 mW CPU & 548 mW GPU caps at 48-54 C, locking Gold to 1113/1401 MHz & GPU to 300 MHz. Disabling it keeps XNU's native SDM636 TSENS `thermal_guard()` active.
- **Stage 2 uV (`2019`):** Gold `640/684/748/964 mV`, Silver `600/768/880/948 mV` (70-160 mV above AGNi CPR floor).
- **Verified:** Standby `81.8 mA` (`315 mW`, min `73 mA`, ~48.9 h); active (`491 s`) `296.6 mA` (`1120 mW`), `340 s` @ `2457 MHz`, `39-69 C`, `cap 128`, `rec: 0`, `ERR: 0`.

### 2026-12-25 — Milestones: GPS/Privacy/Date (`2020`), Efficiency Idle (`2017`/`2021`), Live Weather & `sapd-ios` (`2022`)
- **GPS / Privacy / Date & Time (`2020`, `libtulip-locfix.dylib`):** Bypassed `-[CLMescalSigner initInSilo:]` + `CLSilo` cohorts with `lv_pds=1`; Location Services & Date/Time menus open cleanly, GPS active.
- **Efficiency & Deep Idle (`2017` + `2021`):** Added `595/600 MHz` PLL-off idle step (`l=31`, `652/616 mV`), full Silver/Gold uV, screen-off-only `SIGSTOP`/`SIGCONT` (`coreduetd`, `biomed`, `dasd`, `duetexpertd`) + 10 always-stopped daemons, `sweetlog=0` safe polling. Verified: screen-off CPU `all 7–14` (18× drop), `30–31 °C`, **`76 mA`** (`sweetlog=1`) / **`~65–70 mA`** daily.
- **Live Apple Weather & On-Device SAP (`2022`, `sapd-ios`):** Cross-built `sapd-ios` (Go + `ipatool v2.7.0` + Unicorn 2.1.4 + CoreFP) on `macos-15-intel`, installed to `/var/mobile/sapd/` via Wi-Fi `backboardd` puller (`127.0.0.1:8099/sign`, `200 OK` 501 B sig), injected `libtulip-mescal.dylib` (`mkpayload_tulip.py` updated). Live Weather verified on device.
- **Live App Store Catalog (`tulip-store.yml`):** Bundled `inject_store.c` (TR `143480-2,29`, `arm64` `nop`/`ret` + iOS 16 encoder guard) into `libtulip-mescal.dylib`. Today/Games/Apps/Arcade/Search load live from Apple `amp-api` on device.

### 2026-12-26 — TulipIPA v2.1, TulipSettings (`2024`), LED & IR (`2025`)
- **TulipIPA v2.1:** Wi-Fi `:8080` dashboard (`.ipa` install, uninstall, CrashReporter, dark UI, `idleTimerDisabled`, App Manager).
- **TulipSettings (`2024`):** Live `kern.tulip.*` sysctls (Gold/Silver/GPU MHz, temp, OC/Stock, GPU, uV, `cam_tele`, `SWEETLOG`) verified live.
- **HW Extras (`2025` + `TulipIR` v2):** PM660L front white LED (`0x3b300`/`0x3d000`, live + auto-charge); IR blaster verified on `GPIO 24` (`NORTH`, NEC TV + Mitsubishi Heavy `ir_mhi`, `GPIO 53` guarded); FP `GPIO 20` (`SOUTH`) reset / `GPIO 72` IRQ.

### 2026-12-27 — GPU Idle (`2026`), Opt-In OC (`2028`) & Fixes
- **GPU (`2026`):** `150/200 MHz` idle + `572 mV` uV verified; >430 MHz unstable on A509, capped at `430 MHz`.
- **OC (`2028`):** Default OFF (`lv_max_oc=0`, opt-in `=1`). `145 Hz` touch, `900 kHz` I2C, DDR/NoC, `512 KiB` eMMC & `480 MHz` MM OC verified; fixed DSI 14nm PLL SW-reset (`sv_pll[]`/`cmn`) for `70/75 Hz`.
- **Fixes:** `2022` AppStore inject dropped (CPU drain, Weather kept); `2025` v3 auto LED + `38.095 kHz` IR; `2027` `lv_cell=0` (early boot hang).

### Opt-In OC Table (`2028`, default `lv_max_oc=0`)
All OCs default OFF (`lv_max_oc=0`, opt-in `=1`). Live check: `sysctl kern.tulip.oc_state` (also in `TulipSettings`).

| Subsystem | Stock | Opt-In OC | Safety / Rollback | Flag |
|---|---|---|---|---|
| **Display (DSI 14nm PLL)** | `60 Hz` (`~200M` MDP) | **`70–75 Hz`** (`300/412.5M` MDP5, on wake `0x28/0x10->0x11/0x29`) | Auto-rollback to ABL `60 Hz` on fault | `lv_disp_oc=1 lv_disp_hz=70` |
| **Touch (`NT36672A`)** | `100 Hz` (`10ms`, pri 81) | **`145 Hz`** (`6.9ms`, RT pri 93) | IRQ/poll 145 Hz | `lv_touch_oc=1 lv_touch_hz=145` |
| **Touch I2C (FM+)** | `~330 kHz` (`2 mA`) | **`~900 kHz`** (`450ns`, `8 mA`) | Auto-fallback to `330 kHz` on >=3 errors | `lv_touch_i2c_oc=1` |
| **LPDDR4X (`BIMC`)** | `1296/1804.8 MHz` | **`2112->1862.4->1804.8 MHz`** | Highest RPM-accepted XBL clock | `lv_ddr_oc=1` |
| **5x NoC Buses** | `200/100/50/320/150M` | **`266.7/133.3/100/465/266.7M`** | RPM ACK step-down; sleep set stock | `lv_bus_oc=1` |
| **eMMC 5.1 (`SDCC1`)** | `32 KiB` ADMA2 | **`512 KiB`** chained (`160/25 us`) | Boot `memcmp` -> `60 KiB` fallback | `lv_emmc_oc=1 lv_emmc_kb=512` |
| **Cam / JPEG / Venus** | `120–400 MHz` | **`480 MHz`** VFE/CPP/JPEG/Venus, CSI `404`, PHY `269` | `MMPLL7->MMPLL0->GPLL0` cascade | `lv_mm`/`cam`/`jpeg`/`venus_oc=1` |
| **CPU (`Kryo 260`)** | `1.80 / 1.61 GHz` | **`2.46 / 2.02 GHz`** (`2.21/1.84` touch) | TSENS `thermal_guard()` | `lv_cpu_oc=1` |
| **GPU (`Adreno 509`)** | `430 MHz` | **Stock `430 MHz`** (`150–200M` idle) | `>430 MHz` unstable on `tulip` | `lv_gpu_oc=0 lv_gpu_hi=430` |

## Display 70 Hz & GPU > 430 MHz OC — Closed (2026-12-27)
- **Display 70 Hz OC (`lv_disp_oc=0`, native 60 Hz):** DSI0 PLL runs at 70 Hz in HW, but iOS 16 `D22AP` `CADisplayLink` is hard-capped at 60.0 FPS (verified with `sweetfb_vhz=120 sweetfb_lock=0`). Caused scanline shimmer in 30/60 FPS video; closed unless a userland ProMotion hook is added.
- **GPU > 430 MHz OC (`lv_gpu_oc=0`, stock 430 MHz):** Adreno 509 glitches/blacks out even at 465 MHz despite `rwcx/rwmx 0x180` + `mem_acc` (`0x1fcf004`) (CPU/audio stay alive). Stock 430 MHz + 300/150 MHz idle is stable; `2030` keeps read-only `/api/oc` voltage/fuse diag.

### 2026-12-28 — PM660 9V QC 3.0 (`2031`), I2C2 (`2032`), PSCI 1.0 (`2033`) & CX uV
- **GPU/CX uV (`lv_gfx_lvl=0x100`):** Verified at 430 MHz: `cx=904→804 mV` (`-100 mV`), `mx=948→904 mV`.
- **PM660 9V QC 3.0 (`2031`):** Verified at 41% SoC: **+2542 mA (+11.03 W net, ~15 W wall, 28.0 °C / Die 31.6 °C)** w/ `fcc=2500mA icl=2000mA` (9V HVDCP active).
- **SMB1351 (`2032`):** Full `0x08..0x77` scan on `i2c@c176000` (`GPIO 6/7`) found only `0x60` (`FAN53526`); SMB1351 unpopulated on this board, PM660 handles all fast charging.
- **PSCI 1.0 (`2033`):** `cpu_idle()` `0x22` (`v=0x10000 f=0x3`) verified screen-off (`g=61918 s=9487`) and always-on (`m=2`) with **0 errors**.

### 2026-12-29 — 60 FPS Direct Scanout (`2036`), eMMC Cache (`2034`/`2035`) & 4-Step GPU (`2039`) & HS400 ES (`2040`/`2041`)
- **60 FPS (`2036`, verified):** Unlocked GPU pool + MDP5 QSEED3 direct scanout for `828×1792`: `direct 0 copied 27` → **`direct 53 copied 0`**, **`pool 43/43 MB`**, flush **`633 MB/5s → 32 KB/5s`**, **27 → 53 FPS**, Silver `90% → 2–8%`, `51–53 °C`.
- **eMMC & QC 3.0:** `2034`/`2035` (`lv_emmc_cache=1`), `1611–1619` sync, and PM660 peak **`+3507 mA (+15.35 W)`** verified.
- **4-Step GPU (`2039`):** `150/200/300/430 MHz` verified (`gpu=150/430MHz`); >430 MHz (`2037`/`2038`) closed.
- **eMMC HS400 ES (`2040`/`2041`):** 14LPP DLL + `RCLK_TOGGLE` (`0x258|=2`), `lv_emmc_hs400=1/2` verified (`t:3`, `rcg:507` 384/192 MHz DDR, `st:985`, `37.8°C`).
- **Note:** Keep `lv_emmc_cache` OFF on test builds; added `TulipIPA` `/api/reregister` (7/7 OK).

### 2026-12-30 — Wi-Fi Fix (`2042`), Upstream `1621–1626`, `TulipIPA` & 4G (`2027`)
- **Wi-Fi (`2042`, verified):** `topaz_wlan_leave()` + RPM off + PMIC hard reset (`ud_pon_type=7`, `tl_hard_reboot=0`); auto-connects across consecutive reboots.
- **eMMC (`2041`):** HS400 ES default ON (`hs4=2`); removed `2037`/`2038`.
- **Upstream & 4G (`2027`):** `1621–1626` + `lvfs.py`; Turkcell LTE (`286-01`, `rat=8`) + `IPA v3.1 BAM OK` (`ee0=0x8009f83f`).
- **Other:** `TulipIPA` Web/native `FilesVC` (`fs.h`), `docs/GPU-OC-POSTMORTEM.md`.
- **CPU Max UV & Silver Fix (`2043`, verified):** `1345` `sv_mv_lo < 700` guard pinned Silver at `872 mV`; `2018` `640/600 mV` floors blocked `572 mV`. Lowered all floors to `560 mV` (`Gold 572/584/672/736`, `Silver 572/588/700/720 mV`, `lv_silver_mv_2016=872`). Post-stress **`40–42 °C`**, 0 faults (`rec 0/0`).

### 2026-12-31 — Cold-Boot USB 480 Mbps (`2044`), Governor Hold (`2045`) & `TulipSettings` 4G/LTE
- **Cold-Boot USB 480 Mbps WinUSB (`2044`, verified):** `QUSB2` (`0x0c012000`) `0xb4 &= ~1u` (32-bit, PLL lock `st=30`), `0xc4 &= ~0x40u` (clears ABL's `UTMI_TEST_MUX_SEL` bit 6 to return UTMI control to DWC3), pre-`DCTL_CSFTRST` `QSCRATCH 0x08` `9u` (`PIPE_UTMI_CLK_SEL|PIPE3_PHYSTATUS_SW`, fixes `DEPCMD0 0x401` timeout), deferred PM660L `L1 (925 mV)`+`L7 (3.1 V)` RPM vote, and `0471` EP0 `ENDTRANSFER`. Live (`x60`): `u=35/00`, `ds=00039cd8` (HS `U0`), `in=00000000/00000c52`, Windows `VID_1209&PID_0006` (`MI_00`/`MI_01` OK), `lvfs.py ping -> LVFS OK (port 7000)`.
- **CPU/GPU Governor Hold (`2045`) & Default USB (`x62`, verified):** `2044` defaults `tl_rpm=1, tl_ep0=1` (no `tl_usb_*` args needed). `2045`: CPU `cd_hold=6` (600 ms), `cd_touch_ms=1800`, 595 MHz idle drop `<25%`/600 ms (stay `<40%`); GPU `gcool=5/6/8` (`18%/12%`). Added native 4G/LTE control card, APN dialog, and 4G Log tab to `TulipSettings` (`cell.h`).

### 2027-01-01 — PSCI Phase 2 Gold 1-3 `CPU_OFF/ON` (`2047`, `x73`)
- **PSCI Phase 2 Gold 1-3 CPU_OFF/ON (`2047`, `x73`, verified):** Powers off Gold 1-3 (`0x101..0x103`) via `PSCI_CPU_OFF (0x84000002)` 3s after screen-off (`300075 0 0 0`, 31–33 °C) and wakes via `PSCI_CPU_ON (0xC4000003)` on screen-on (`tl_psci_off=1`, `kern.tulip.psci_off`/`p2_state`). Includes `quiesceCPU()->haltCPU()`, `ml_cpu_can_exit()`, `ARM_CPU_ON_SLEEP_PATH`, Gold 0 `0x22` guard, DVFS freeze (`tulip_p2_busy`), `thread_bind(Gold 0)`, `CNTV_CTL_EL0=0`/`ICC_IGRPEN1_EL1=0` + `PSCI_AFFINITY_INFO` → **18/18 (100%) across 6 consecutive cycles**.
- **PSCI Phase 2 v2 Silver 1-3 (`2047`, `x75`, verified):** `psci_off=3/4` powers off Gold 1-3 + Silver 1-3 (`0xEE`, **8→2 cores**: Gold 0 + Silver 0) with per-cluster `0x22` guard; verified **24/24 (100%)** across 4 cycles (`tl_psci_off=3` daily + `TulipSettings` `P2 6-Core`).
- **Bloat Trim (`2017`, `x74`, verified):** Added 6 zero-risk daemons (`wifip2pd`, `analyticsd`, `diagnosticd`, `assistantd`, `parsec-fbf`, `geoanalyticsd`) + `lv_bg_duty=6`.
- **Background App Keepalive (`2048`, `x76`, verified):** Suppresses `0xDEAD10CC` kills (`tl_no_dead10cc=1`, verified live on `YouTube[273]`), adds 256 MB inactive RAM floor for UI apps (`tl_app_bg_mb=256`), and adds `wifianalyticsd` to `2017`.
- **Notification Prompt Silencer (`notif_quiet.m`, `422a9b4`, verified):** Swizzles `UNUserNotificationCenter`/`UIApplication` in `libtopaz-inject.dylib` (verified on YouTube); added 45s `tulip-inject.yml` (`d4d80db`), `userland-tulip.yml` (`08e1f26`), and `kernel.development.tulip`/`TULIP:` branding (`0d9ba36`).
- **Hardware GPS / GNSS (`2049`, `x77` + `gps_bridge.m`, verified):** On-demand `QMI LOC` (`kern.tulip.gps_ctl`/`gps_fix`) -> `libtulip-locfix.dylib` (`CLSimulationManager`) without `CommCenter` + `TulipSettings` toggle/telemetry; verified offline (Wi-Fi off) outdoors with **29/35 SVs, 36.2 dB-Hz, ±3 m** accuracy in Compass.

### 2027-01-02 — 4G/LTE Data (Safari & YouTube), Persistent RTC (`2050`) & `TulipControl`
- **4G/LTE Cellular Data (`2046`, `x81`/`x82` + `cell_sc_bridge.m`, verified live):** `IPA v2.6L` + `QMI_IPA` + `en1` + `SCDynamicStore` bridge (`kern.tulip.cell_state` -> `IPv4`/`DNS`/`Global`) brings up Safari, YouTube, A-GPS/reverse geocoding, and Wi-Fi <-> 4G handover. `ctl=2` now preserves an active session (`tulip_cell_data && wds_pkt_handle != 0`).
- **Persistent Offline PM660 RTC (`2050`, `x82`, verified live):** `sweet_rtc_set()` persists `secs - rtc_raw` to `/private/var/db/tulip_rtc_off` when SPMI write returns `-4`, and restores wall-clock time right after `lavender_userland_install()` on reboot.
- **`TulipControl` (`userland/tulip-control`, verified live):** Minimal big-button Control Center app with live 5-bar cellular signal meter, 4G Data & HW GPS toggles, Wi-Fi/Bluetooth status, Brightness slider, and Flashlight.
