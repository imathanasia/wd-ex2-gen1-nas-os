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
make_stub tar 'mkdir -p "$WD_MOUNT_DIR/etc"; echo "UUID=stale / ext4 defaults 0 1" > "$WD_MOUNT_DIR/etc/fstab"; echo "root:!:1:0:99999:7:::" > "$WD_MOUNT_DIR/etc/shadow"'
make_stub wd-fix-fstab 'exit 0'
cat > "$BIN/df" <<EOF
#!/bin/sh
echo "df \$*" >> "$CALLS"
echo "Filesystem 1K-blocks Used Available Use% Mounted on"
echo "none 1000 1 \${WD_DF_AVAIL:-200000} 1% $MNT"
EOF
chmod +x "$BIN/df"

printf 'fixture\n' > "$TMP/source.tar"

export PATH="$BIN:$PATH"
export WD_TEST_DEVICE=1
export WD_MOUNT_DIR="$MNT"
export WD_FIX_FSTAB="$BIN/wd-fix-fstab"
export WD_DF_AVAIL=200000

run() { sh "$PREPARE" "$@" >/dev/null 2>&1 && return 0 || return 1; }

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

echo "PASS: $PASS cases"
