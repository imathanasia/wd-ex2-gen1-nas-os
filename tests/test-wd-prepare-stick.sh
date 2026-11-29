#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
PREPARE="$ROOT/scripts/wd-prepare-stick"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
BIN=$TMP/bin
MNT=$TMP/mnt
CALLS=$TMP/calls
mkdir -p "$BIN" "$MNT"
: > "$CALLS"
PASS=0

fail() { echo "FAIL: $*" >&2; exit 1; }

make_stub() {
  name=$1
  body=$2
  cat > "$BIN/$name" <<EOF
#!/bin/sh
echo "$name \$*" >> "$CALLS"
$body
EOF
  chmod +x "$BIN/$name"
}

make_stub fdisk 'exit 0'
make_stub mke2fs 'exit 0'
make_stub dd 'exit 0'
make_stub mount 'exit 0'
make_stub umount 'exit 0'
make_stub sync 'exit 0'
cat > "$BIN/tar" <<EOF
#!/bin/sh
echo "tar \$*" >> "$CALLS"
[ "\${WD_TAR_MODE:-}" = empty ] && exit 0
mkdir -p "\$WD_MOUNT_DIR/etc" "\$WD_MOUNT_DIR/sbin" "\$WD_MOUNT_DIR/lib/modules/6.12.117-wdnas"
echo 12 > "\$WD_MOUNT_DIR/etc/debian_version"
echo "UUID=stale / ext4 defaults 0 1" > "\$WD_MOUNT_DIR/etc/fstab"
echo "root:!:1:0:99999:7:::" > "\$WD_MOUNT_DIR/etc/shadow"
printf '#!/bin/sh\\n' > "\$WD_MOUNT_DIR/sbin/init"
chmod +x "\$WD_MOUNT_DIR/sbin/init"
: > "\$WD_MOUNT_DIR/lib/modules/6.12.117-wdnas/modules.dep"
EOF
chmod +x "$BIN/tar"
cat > "$BIN/wget" <<EOF
#!/bin/sh
echo "wget \$*" >> "$CALLS"
OUT=
URL=
while [ \$# -gt 0 ]; do
  case "\$1" in
    -O) OUT=\$2; shift 2 ;;
    http*) URL=\$1; shift ;;
    *) shift ;;
  esac
done
SRC="\$WD_URL_FIXTURE"
case "\$URL" in *.sha256) SRC="\$WD_URL_FIXTURE.sha256" ;; esac
cp "\$SRC" "\$OUT"
EOF
chmod +x "$BIN/wget"
make_stub wd-fix-fstab 'exit 0'
cat > "$BIN/df" <<EOF
#!/bin/sh
echo "df \$*" >> "$CALLS"
echo "Filesystem 1K-blocks Used Available Use% Mounted on"
echo "none 1000 1 \${WD_DF_AVAIL:-200000} 1% $MNT"
EOF
chmod +x "$BIN/df"

printf 'fixture\n' > "$TMP/source.tar"
sha256sum "$TMP/source.tar" > "$TMP/source.tar.sha256"
printf 'fixture\n' > "$TMP/url-source.tar"
sha256sum "$TMP/url-source.tar" > "$TMP/url-source.tar.sha256"

export PATH="$BIN:$PATH"
export WD_TEST_DEVICE=1
export WD_MOUNT_DIR="$MNT"
export WD_FIX_FSTAB="$BIN/wd-fix-fstab"
export WD_DF_AVAIL=200000
export WD_URL_FIXTURE="$TMP/url-source.tar"

run() {
  OUT=$(sh "$PREPARE" "$@" 2>&1) || { echo "$OUT" >&2; return 1; }
  return 0
}

if run --device /dev/sdb --tarball "$TMP/source.tar"; then
  fail "missing confirmation was accepted"
fi
[ ! -s "$CALLS" ] || fail "stub called before confirmation"
PASS=$((PASS + 1))

: > "$CALLS"
if run --device /dev/nvme0n1 --tarball "$TMP/source.tar" --confirm ERASE; then
  fail "nvme device was accepted"
fi
[ ! -s "$CALLS" ] || fail "stub called for nvme device"
PASS=$((PASS + 1))

: > "$CALLS"
if run --device /dev/sdb1 --tarball "$TMP/source.tar" --confirm ERASE; then
  fail "partition device was accepted as a disk"
fi
[ ! -s "$CALLS" ] || fail "stub called for partition device"
PASS=$((PASS + 1))

: > "$CALLS"
run --device /dev/sdb --tarball "$TMP/source.tar" --confirm ERASE || fail "valid run failed"
grep -q '^wd-fix-fstab ' "$CALLS" || fail "wd-fix-fstab was not called"
grep -q '^fdisk ' "$CALLS" || fail "fdisk was not called"
grep -q '^mke2fs ' "$CALLS" || fail "mke2fs was not called"
PASS=$((PASS + 1))

: > "$CALLS"
export WD_DF_AVAIL=100
if run --device /dev/sdb --tarball "$TMP/source.tar" --confirm ERASE; then
  fail "low free space was accepted"
fi
PASS=$((PASS + 1))

: > "$CALLS"
export WD_DF_AVAIL=200000
run --device /dev/sdb --tarball 'https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/download/v1.0.0/wd-release-final-20261118T013725Z.tar.xz' --confirm ERASE \
  || fail "URL source failed"
grep -q '^wget ' "$CALLS" || fail "URL source was not downloaded"
PASS=$((PASS + 1))

: > "$CALLS"
rm -rf "$MNT"/*
export WD_TAR_MODE=empty
if run --device /dev/sdb --tarball "$TMP/source.tar" --confirm ERASE; then
  fail "missing golden markers were accepted"
fi
unset WD_TAR_MODE
PASS=$((PASS + 1))

cp "$TMP/source.tar" "$TMP/nosidecar.tar"
if run --device /dev/sdb --tarball "$TMP/nosidecar.tar" --confirm ERASE; then
  fail "missing sha256 sidecar was accepted"
fi
PASS=$((PASS + 1))

echo "PASS: $PASS cases"
