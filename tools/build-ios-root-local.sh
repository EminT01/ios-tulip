#!/bin/bash
# Build the whole iOS root locally (WSL/Linux), one command:
#   IPSW download -> DMGs -> HFS+ img (mkiosroot.sh) -> SWEET tweaks + tulip fixes -> fsck removal -> Android sparse img (simg)
#
#   bash tools/build-ios-root-local.sh [WORKDIR]        (default WORKDIR: ~/iosroot-build)
#
# Optional environment variables:
#   IPSW=/path/to/iPhone10,3,iPhone10,6_16.7.16_20H392_Restore.ipsw   (skip 6 GB download if you already have the IPSW)
#   NO_LOCALE=1 NO_TZ=1                                               (keep default English locale instead of tr-TR / Europe/Istanbul)
#   NO_A11Y=1                                                         (skip default AssistiveTouch / Reduce Motion / Reduce Transparency)
#   SIZE=16G                                                          (raw HFS+ size before XNU auto-grow)
#
# Result: WORKDIR/ios16-root.img   (raw journaled HFS+, for loop mounts / checks)
#         WORKDIR/ios16-root.simg  (sparse, for: fastboot flash userdata ios16-root.simg)
#
# Needs ~60 GB free, sudo, and these packages (installed automatically on Debian/Ubuntu):
#   hfsprogs rsync libarchive-tools python3 curl android-sdk-libsparse-utils + apfs-fuse (built from source)
# NOTE: flashing userdata ERASES Android data on the phone.
set -euo pipefail

W=$(realpath -m "${1:-$HOME/iosroot-build}")
REPO=$(cd "$(dirname "$0")/.." && pwd)
IPSW_URL="https://updates.cdn-apple.com/2025FallFCS/fullrestores/122-77006/1158E502-D76D-4226-AA06-ED5E30CD1111/iPhone10,3,iPhone10,6_16.7.16_20H392_Restore.ipsw"
IPSW_SRC="${IPSW:-}"
[[ -n "$IPSW_SRC" ]] && IPSW_SRC=$(realpath "$IPSW_SRC")
SIZE=${SIZE:-16G}
MNT=/mnt/iosroot-build

step() { printf '\n=== %s ===\n' "$*"; }
mkdir -p "$W"; cd "$W"

step "1/9 tools"
need=()
for t in mkfs.hfsplus bsdtar rsync curl python3 img2simg; do command -v "$t" >/dev/null 2>&1 || need+=("$t"); done
if ((${#need[@]})) || ! command -v apfs-fuse >/dev/null 2>&1; then
	sudo apt-get update
	sudo apt-get install -y hfsprogs rsync libarchive-tools curl python3 android-sdk-libsparse-utils \
		git g++ cmake libfuse3-dev libbz2-dev zlib1g-dev
fi
# hfsprogs puts mkfs.hfsplus / fsck.hfsplus in /sbin
export PATH="/usr/local/bin:/usr/sbin:/sbin:$PATH"
if ! command -v apfs-fuse >/dev/null 2>&1; then
	step "apfs-fuse (build from source)"
	[[ -d apfs-fuse ]] || git clone --recursive --depth 1 https://github.com/sgan81/apfs-fuse.git
	(cd apfs-fuse && mkdir -p b && cd b && cmake .. -DCMAKE_BUILD_TYPE=Release && make -j"$(nproc)" && sudo cp apfs-fuse /usr/local/bin/)
fi

step "2/9 IPSW"
if [[ ! -d dmgs ]]; then
	if [[ -n "$IPSW_SRC" ]]; then
		[[ -s "$IPSW_SRC" ]] || { echo "Error: IPSW not found at $IPSW_SRC" >&2; exit 1; }
		echo "Using local IPSW: $IPSW_SRC"
		IPSW_FILE="$IPSW_SRC"
	else
		if [[ ! -s ipsw.ipsw ]]; then
			curl -L --retry 5 -C - -o ipsw.ipsw "$IPSW_URL"
		fi
		IPSW_FILE="ipsw.ipsw"
	fi
	ls -la "$IPSW_FILE" 2>/dev/null || true

	step "3/9 DMGs"
	mkdir -p dmgs.tmp
	bsdtar -xf "$IPSW_FILE" -C dmgs.tmp --include="*.dmg"
	mv dmgs.tmp dmgs
	[[ -z "$IPSW_SRC" ]] && rm -f ipsw.ipsw
else
	step "3/9 DMGs (cached)"
fi
ls -laS dmgs/ | head

step "4/9 normalize (strip IM4P wrapper in front of the APFS container)"
python3 -I - <<'EOF'
import struct, os, glob
def find_container(path):
    with open(path, 'rb') as f:
        f.seek(0, 2); size = f.tell()
        f.seek(max(0, size - 512)); tail = f.read(512)
        f.seek(0); head = f.read(1 << 20)
    if tail[:4] == b'koly':
        print(path, ': UDIF -> keep'); return None
    start = 0
    while True:
        j = head.find(b'NXSB', start)
        if j < 0: break
        x = j - 32
        if x >= 0:
            oid = struct.unpack('<Q', head[x+8:x+16])[0]
            bs = struct.unpack('<I', head[x+36:x+40])[0]
            bc = struct.unpack('<Q', head[x+40:x+48])[0]
            if oid == 1 and bs == 4096 and bc * bs == size - x:
                return x
        start = j + 1
    return None
for path in sorted(glob.glob('dmgs/*.dmg')):
    x = find_container(path)
    if x is None: continue
    if x == 0:
        print(path, ': raw APFS, ok'); continue
    with open(path, 'rb') as f, open(path + '.apfs', 'wb') as out:
        f.seek(x)
        while True:
            c = f.read(1 << 24)
            if not c: break
            out.write(c)
    os.replace(path + '.apfs', path)
    print(path, ': stripped', x, 'bytes')
EOF

step "5/9 HFS+ image (mkiosroot.sh, $SIZE)"
OS=$(ls dmgs/087-86698-*.dmg | head -1)
SYSOS=$(ls dmgs/087-86593-*.dmg | head -1)
APPOS=$(ls dmgs/087-86622-*.dmg | head -1)
rm -f ios16-root.img ios16-root.simg
sed 's/\r$//' "$REPO/tools/mkiosroot.sh" > mkiosroot.run.sh
bash mkiosroot.run.sh "$OS" "$SYSOS" "$APPOS" ios16-root.img "$SIZE"
ls -la ios16-root.img

step "6/9 SWEET tweaks & tulip fixes"
sudo mkdir -p "$MNT"
sudo mount -t hfsplus -o loop,force ios16-root.img "$MNT"
trap 'sudo umount "$MNT" 2>/dev/null || true' EXIT
sudo python3 "$REPO/tools/sweet-root-tweaks.py" "$MNT"
sudo python3 "$REPO/tools/sweet-root-fixes.py" "$MNT"

step "7/9 remove fsck jobs from launchd.plist"
sudo python3 -I - "$MNT" <<'EOF'
import plistlib, os, sys
root = sys.argv[1]
path = root + '/System/Library/xpc/launchd.plist'
st = os.stat(path)
pl = plistlib.loads(open(path, 'rb').read())
removed = []
for key in list(pl):
    jobs = pl[key]
    if not isinstance(jobs, dict): continue
    for l in list(jobs):
        job = jobs[l]
        if not isinstance(job, dict): continue
        text = ' '.join(str(a) for a in (job.get('ProgramArguments') or [])) + ' ' + str(job.get('Program') or '')
        if 'fsck' in l.lower() or 'fsck' in text.lower():
            removed.append((key, l)); del jobs[l]
open(path, 'wb').write(plistlib.dumps(pl, fmt=plistlib.FMT_BINARY))
os.chown(path, st.st_uid, st.st_gid); os.chmod(path, st.st_mode & 0o7777)
print('removed:', removed)
EOF

step "8/9 stub fsck / fsck_apfs with /sbin/mount (exits instantly)"
for f in fsck fsck_apfs; do
	if [[ -e "$MNT/sbin/$f" ]]; then
		sudo cp -f "$MNT/sbin/mount" "$MNT/sbin/$f"
		sudo chown 0:0 "$MNT/sbin/$f"; sudo chmod 755 "$MNT/sbin/$f"
		echo "stubbed /sbin/$f"
	fi
done
sync
sudo umount "$MNT"; trap - EXIT
sudo fsck.hfsplus -fy ios16-root.img || true

step "9/9 sparse image"
img2simg ios16-root.img ios16-root.simg
ls -la ios16-root.img ios16-root.simg
echo
echo "Ready: $W/ios16-root.simg"
echo "Flash (phone in fastboot, ERASES userdata):"
echo "  C:\\platform-tools\\fastboot.exe flash userdata <path>\\ios16-root.simg"
