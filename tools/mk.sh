#!/bin/bash
# Tek komut: CI payload'unu indir, boot img kur, (FLASH=1 ise) flash'la.
#
#   FLASH=1 bash ~/ios-tulip/tools/mk.sh [EXTRA] [PAYLOAD] [BRANCH]
#
#   EXTRA    ek boot-arg ("sweetbattery=0 sweetlog=1 tulipusbd=2" gibi)
#   PAYLOAD  zip icindeki payload (varsayilan tulip-wide-w750 = iPhone 8)
#   BRANCH   hangi branch (varsayilan main -> "latest"; digerleri "latest-<branch>")
#   FLASH=1  uret + fastboot ile yaz + reboot   (BASH'ten ONCE yazilmali)
#
# Ornekler:
#   FLASH=1 bash ~/ios-tulip/tools/mk.sh
#   FLASH=1 bash ~/ios-tulip/tools/mk.sh "" "" gpu-test
#   FLASH=1 bash ~/ios-tulip/tools/mk.sh "sweetlog=1 tulipusbd=2"
set -e
REPO=${REPO:-$HOME/ios-tulip}
WIN=${WIN:-/mnt/c/Users/$USER}
FASTBOOT=${FASTBOOT:-/mnt/c/platform-tools/fastboot.exe}

# "VAR=deger" seklinde gelen argumanlari ortam degiskeni olarak kabul et
# (bash tools/mk.sh "" "" FLASH=1  gibi yanlis sirada yazilsa da calissin)
ARGS=()
for a in "$@"; do
	case "$a" in
		# Only a single word like FLASH=1 counts as an environment variable. A value with
		# spaces is a boot-arg string for the kernel and must stay positional.
		[A-Za-z_][A-Za-z0-9_]*=*)
			case "${a#*=}" in
				*" "*) ARGS+=("$a") ;;
				*)     export "${a?}" ;;
			esac ;;
		*) ARGS+=("$a") ;;
	esac
done
set -- "${ARGS[@]:-}"

EXTRA_ARGS="$1"
NAME=${2:-tulip-wide-w750}
BRANCH=${3:-main}
if [ "$BRANCH" = "main" ]; then TAG=latest; else TAG="latest-$BRANCH"; fi

git -C "$REPO" pull -q --ff-only 2>/dev/null || echo "(git pull atlandi)"

Z=$(mktemp -d "${TMPDIR:-$HOME/work/tmp}/mk.XXXXXX")/tulip-payload.zip
URL="https://github.com/EminT01/ios-tulip/releases/download/$TAG/tulip-payload.zip"
echo "indiriliyor: $TAG"
if ! curl -fL --retry 3 -o "$Z" "$URL"; then
	echo "HATA: '$TAG' release'i yok. Branch'i CI'da bir kez derle:"
	echo "  gh workflow run xnu-tulip.yml -R EminT01/ios-tulip --ref $BRANCH"
	exit 1
fi
curl -fsS "https://api.github.com/repos/EminT01/ios-tulip/releases/tags/$TAG" \
	| python3 -c 'import sys,json;print("  " + (json.load(sys.stdin).get("body") or ""))' 2>/dev/null || true

OUT=$(NAME="$NAME" EXTRA="$EXTRA_ARGS" bash "$REPO/tools/mkboot.sh" "$Z" | sed -n 's/^READY: //p')
[ -f "$OUT" ] || { echo "imaj kurulamadi"; exit 1; }
cp "$OUT" "$WIN/tulip.img"
echo "READY: $WIN/tulip.img   ($TAG, payload $NAME${EXTRA_ARGS:+, extra: $EXTRA_ARGS})"
echo "Windows:  C:\\platform-tools\\fastboot.exe flash boot C:\\Users\\<USER>\\tulip.img  ; C:\\platform-tools\\fastboot.exe reboot"
if [ -n "$FLASH" ]; then
	"$FASTBOOT" flash boot "$(wslpath -w "$WIN/tulip.img")" && "$FASTBOOT" reboot
fi
