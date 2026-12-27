
### 2026-12-26 / 2026-12-27 — TulipSettings, IR/LED, GPU Gov & 2028 Opsiyonel OC
- **`2024` + `TulipSettings.app`:** Canlı `kern.tulip.*` sysctl'leri (Gold/Silver/GPU saatleri, sıcaklık, CPU profili, uV).
- **`2025` v3 + `TulipIR.app`:** Ön beyaz LED (`PM660L 0x3b300/0x3d000`, şarjda otomatik) ve `GPIO 24` IR (`cntvct_el0` 38.095 kHz MHI klima + NEC TV); parmak izi (`RST 20`, `IRQ 72`).
- **`2026` GPU Gov & uV:** `572 mV` ekran kapalı uV varsayılan (`2.3%/saat` gerçek pil testi) + boşta `150/200 MHz` GPU (A509 tavanı güvenli `430 MHz`).
- **`2022` & `2028` Temizliği:** AppStore mescal inject kapatıldı (Hava Durumu aktif); `2028` OC'lerin tamamı varsayılan kapalı (`lv_max_oc=0`, `=1` ile açılır) + DSI 14nm PLL `sv_pll[]` düzeltildi.
- **Hızlı Şarj (`#8`) DTB Referansı:** `SMB1351 @ 0x1d` (`i2c@c176000`) + `PM660` (`2.5 A` FCC / `2.0 A` USB / `4.408 V`).
