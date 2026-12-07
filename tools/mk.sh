#!/bin/bash
# One command: fetch the latest CI payload (release "latest"), build the boot image, optionally flash it.
#
#   bash ~/ios-tulip/tools/mk.sh "sweetbattery=0 sweetlog=1 tulipusbd=2" [payload-name]
#
#   arg 1     extra boot-args (EXTRA of mkboot.sh)
#   arg 2     payload name inside the zip (default tulip-wide-w750 = iPhone 8 mode)
#   FLASH=1   flash and reboot through the Windows fastboot.exe (phone must be in fastboot mode)
#   WIN=/mnt/c/Users/emint   where the image is copied (always the same name: tulip.img)
#   FASTBOOT=/mnt/c/platform-tools/fastboot.exe
# The image ends up as $WIN/tulip.img (C:\Users\emint\tulip.img), so the Windows flash command never changes.
set -e
REPO=${REPO:-$HOME/ios-tulip}
WIN=${WIN:-/mnt/c/Users/emint}
FASTBOOT=${FASTBOOT:-/mnt/c/platform-tools/fastboot.exe}
EXTRA_ARGS="$1"; NAME=${2:-tulip-wide-w750}
git -C "$REPO" pull -q --ff-only 2>/dev/null || echo "(git pull skipped)"
Z=$(mktemp -d)/tulip-payload.zip
curl -fL --retry 3 -o "$Z" "https://github.com/EminT01/ios-tulip/releases/download/latest/tulip-payload.zip"
echo "payload: $(curl -fsS https://api.github.com/repos/EminT01/ios-tulip/releases/tags/latest | python3 -c 'import sys,json;print(json.load(sys.stdin).get("body",""))' 2>/dev/null)"
OUT=$(NAME="$NAME" EXTRA="$EXTRA_ARGS" bash "$REPO/tools/mkboot.sh" "$Z" | sed -n 's/^READY: //p')
[ -f "$OUT" ] || { echo "image build failed"; exit 1; }
cp "$OUT" "$WIN/tulip.img"
echo "READY: $WIN/tulip.img  (cmdline extra: $EXTRA_ARGS)"
echo 'Windows:  C:\platform-tools\fastboot.exe flash boot C:\Users\emint\tulip.img  &&  C:\platform-tools\fastboot.exe reboot'
if [ -n "$FLASH" ]; then
	"$FASTBOOT" flash boot "$(wslpath -w "$WIN/tulip.img")" && "$FASTBOOT" reboot
fi
