#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
INSTALL="$ROOT/rescue/setup/cgi-bin/install"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
BIN=$TMP/bin
MNT=$TMP/mnt
CALLS=$TMP/calls
STATE=$TMP/install.state
mkdir -p "$BIN" "$MNT/etc"
: > "$CALLS"
printf 'BASE\n' > "$STATE"
printf 'fixture\n' > "$TMP/source.tar"
sha256sum "$TMP/source.tar" > "$TMP/source.tar.sha256"
cp "$TMP/source.tar" "$TMP/nosidecar.tar"
echo 12 > "$MNT/etc/debian_version"
printf '#!/bin/sh\nexit 0\n' > "$MNT/sbin-init"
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

make_stub dd 'exit 0'
make_stub fdisk 'exit 0'
make_stub mke2fs 'exit 0'
make_stub mount 'exit 0'
make_stub umount 'exit 0'
make_stub sync 'exit 0'
make_stub blkid 'echo "UUID=abc TYPE=ext4"'
make_stub tar 'mkdir -p "$WD_MOUNT_DIR/etc"; echo "UUID=stale / ext4 defaults 0 1" > "$WD_MOUNT_DIR/etc/fstab"'
make_stub wd-fix-fstab 'exit 0'

AUTH="Basic $(printf 'admin:WdNasControl2026' | base64 | tr -d '\n')"
export PATH="$BIN:$PATH"
export WD_TEST_INSTALL=1
export WD_MOUNT_DIR="$MNT"
export WD_INSTALL_STATE="$STATE"
export WD_FIX_FSTAB="$BIN/wd-fix-fstab"

run() {
  query=$1
  auth=$2
  OUT=$(HTTP_AUTHORIZATION="$auth" QUERY_STRING="$query" sh "$INSTALL" 2>&1) || true
}

grep -q 'WD_FIX_FSTAB:-/rescue/wd-fix-fstab' "$INSTALL" || fail "installer default fstab helper path is wrong"

run 'confirm=ERASE&dry=1' ''
echo "$OUT" | grep -q 'Status: 401 Unauthorized' || fail "no-auth did not send 401 status: $OUT"
echo "$OUT" | grep -q 'WWW-Authenticate' || fail "no-auth did not send WWW-Authenticate: $OUT"
[ ! -s "$CALLS" ] || fail "stub called without auth"
PASS=$((PASS + 1))

: > "$CALLS"
run "os=/dev/sda1&src=$TMP/source.tar&confirm=ERASE&dry=1" "$AUTH"
echo "$OUT" | grep -q '/dev/sda1' || fail "plan missing /dev/sda1: $OUT"
if echo "$OUT" | grep -q '/dev/sda1p1'; then fail "plan used /dev/sda1p1: $OUT"; fi
PASS=$((PASS + 1))

: > "$CALLS"
run 'os=/dev/sdb&src=https://evil.example/x&confirm=ERASE&dry=1' "$AUTH"
echo "$OUT" | grep -qi 'refused' || fail "evil source not refused: $OUT"
[ ! -s "$CALLS" ] || fail "stub called for evil source"
PASS=$((PASS + 1))

: > "$CALLS"
run "os=/dev/sdb1&existing=1&src=$TMP/source.tar&confirm=ERASE" "$AUTH"
if grep -q '^dd ' "$CALLS" || grep -q '^fdisk ' "$CALLS"; then
  fail "existing mode wiped disk: $(cat "$CALLS")"
fi
grep -q '^mount ' "$CALLS" || fail "existing mode did not mount: $OUT"
PASS=$((PASS + 1))

: > "$CALLS"
printf 'BASE\n' > "$STATE"
run "os=/dev/sdb&src=$TMP/source.tar&confirm=ERASE&dry=1" "$AUTH"
echo "$OUT" | grep -q 'DRY RUN' || fail "dry run marker missing: $OUT"
[ "$(cat "$STATE")" = BASE ] || fail "dry run changed state log"
PASS=$((PASS + 1))

run "os=/dev/sdb&data=/dev/nvme0n1&raid=1&src=$TMP/source.tar&confirm=ERASE&dry=1" "$AUTH"
echo "$OUT" | grep -qi 'refused\|not a block' || fail "unsafe data device accepted: $OUT"
PASS=$((PASS + 1))

run "os=/dev/sdb&src=$TMP/nosidecar.tar&confirm=ERASE&dry=1" "$AUTH"
echo "$OUT" | grep -qi 'sidecar\|checksum' || fail "missing sidecar accepted: $OUT"
PASS=$((PASS + 1))

echo "PASS: $PASS cases"
