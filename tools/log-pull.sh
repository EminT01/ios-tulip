#!/bin/bash
# Telefon recovery'deyken (OrangeFox, adb root) SYSTEM bölümündeki sweetlog ring'ini
# Windows'a indirir.  Kullanım:
#
#   bash ~/ios-tulip/tools/log-pull.sh [SERIAL]
#
# Cikti:
#   C:\Users\<user>\log.txt        tum konsol logu (strings)
#   C:\Users\<user>\log-tulip.txt  yalnizca TULIP / panic satirlari
#
# Gereksinim: cihaz recovery'de, `adb devices` cihazi gormeli.
# NOT: log YALNIZCA sweetlog=1 ile boot edildiyse yazilir.
set -e
SER=${1:-}
ADB=${ADB:-/mnt/c/platform-tools/adb.exe}
WIN=${WIN:-/mnt/c/Users/$USER}
DEV=/dev/block/mmcblk0p61          # SYSTEM: sweetlog ring'i burada
BLOCKS=1025                        # 4 KiB header + 4 MiB ring

if [ -n "$SER" ]; then A="$ADB -s $SER"; else A="$ADB"; fi

if ! $A get-state >/dev/null 2>&1; then
	echo "cihaz yok. 'adb devices' bos; telefonu recovery'ye al ve USB'yi sonra tak."
	exit 1
fi

OUT_ALL="$WIN/log.txt"
OUT_TULIP="$WIN/log-tulip.txt"

echo "okunuyor: $DEV ($BLOCKS blok)"
$A exec-out "dd if=$DEV bs=4096 count=$BLOCKS 2>/dev/null" | strings -a > "$OUT_ALL"
grep -E "TULIP|panic|PANIC" "$OUT_ALL" > "$OUT_TULIP" || true

echo "log.txt        : $(wc -l < "$OUT_ALL") satir"
echo "log-tulip.txt  : $(wc -l < "$OUT_TULIP") satir"
echo
echo "--- ilk TULIP satirlari ---"
head -20 "$OUT_TULIP" 2>/dev/null || echo "(TULIP satiri yok: imaj sweetlog=1 olmadan boot edilmis olabilir)"
