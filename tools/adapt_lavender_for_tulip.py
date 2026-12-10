#!/usr/bin/env python3
"""Adapt ios-lavender XNU patches for Redmi Note 6 Pro (tulip / SDM636).

Reads xnu/patches-lavender/*.patch and writes tulip-adjusted patches to
xnu/patches-tulip-adapted/:
  1. Panel height 2340 -> 2280 (console, touch bounds, edge gesture, QSEED3)
  2. Adreno 512 (0x05010200, GMEM 0x44000) -> Adreno 509 (0x05000900, GMEM 0x22000)
     Note: Adreno 509 uses the same a512_zap firmware and A5xx CP/SMMU layout.
  3. Gold PLL default ceiling capped at L=91 (1747 MHz) for SDM636 (1804 MHz max).
  4. Skips 1133-lavender-max98937.patch (tulip uses TAS2557 speaker amp, not MAX98937).
"""
import glob
import os
import shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "xnu", "patches-lavender")
DST = os.path.join(ROOT, "xnu", "patches-tulip-adapted")

SKIP_PATCHES = {
    "1133-lavender-max98937.patch",  # tulip uses TI TAS2557 amp, not MAX98937
}


def adapt_text(name: str, text: str) -> str:
    # 1. Display & touch height: 1080x2340 -> 1080x2280
    if name in (
        "1000-lavender-console-display.patch",
        "1003-lavender-touch.patch",
        "1010-lavender-touch-edge.patch",
        "1021-lavender-qseed3-fit.patch",
    ):
        text = text.replace("2308 * 4320", "2248 * 4320")
        text = text.replace("2340", "2280")
        text = text.replace("2339", "2279")

    # 2. GPU: Adreno 512 -> Adreno 509 (SDM636)
    if name == "1014-lavender-redwood-gpu.patch":
        text = text.replace("0x05010200", "0x05000900")
        text = text.replace("case 0x01: *value = 512;", "case 0x01: *value = 509;")
        text = text.replace("#define GMEM_SIZE           0x44000", "#define GMEM_SIZE           0x22000")

    # 3. Gold PLL max default for SDM636 (1747 MHz at stock 868 mV)
    if name == "1161-lavender-gold-clock.patch":
        text = text.replace("#define GOLD_L_MAX          115u", "#define GOLD_L_MAX          94u ")

    return text


def main():
    if os.path.exists(DST):
        shutil.rmtree(DST)
    os.makedirs(DST, exist_ok=True)

    count = 0
    for path in sorted(glob.glob(os.path.join(SRC, "*.patch"))):
        name = os.path.basename(path)
        if name in SKIP_PATCHES:
            continue
        with open(path, "r", encoding="utf-8", errors="replace") as f:
            content = f.read()
        adapted = adapt_text(name, content)
        with open(os.path.join(DST, name), "w", encoding="utf-8") as f:
            f.write(adapted)
        count += 1

    print(f"[+] Adapted {count} patches into {DST} (skipped: {sorted(SKIP_PATCHES)})")


if __name__ == "__main__":
    main()
