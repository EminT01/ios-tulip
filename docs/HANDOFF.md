
### 2026-12-26 / 2026-12-27 — TulipSettings, IR/LED, GPU Gov & 2028 Opt-In OC
- **`2024` + `TulipSettings.app`:** Live `kern.tulip.*` sysctls (Gold/Silver/GPU clocks, temp, CPU profile, uV).
- **`2025` v3 + `TulipIR.app`:** Front White LED (`PM660L 0x3b300/0x3d000`, auto on USB/charge) & `GPIO 24` IR blaster (`cntvct_el0` 38.095 kHz MHI AC + NEC TV); FP pins (`RST 20`, `IRQ 72`).
- **`2026` GPU Gov & uV:** `572 mV` screen-off uV default (verified 2.3%/h drain) + `150/200 MHz` idle GPU (`430 MHz` safe ceiling on A509).
- **`2022` & `2028` Cleanup:** Removed AppStore mescal inject (Weather kept); `2028` max-OC defaulted OFF (`lv_max_oc=0`, opt-in via `=1`) + fixed DSI 14nm PLL `sv_pll[]` restore.
- **Fast-Charge (`#8`) DTB Reference:** `SMB1351 @ 0x1d` (`i2c@c176000`) + `PM660` (`2.5 A` FCC / `2.0 A` USB / `4.408 V`).
