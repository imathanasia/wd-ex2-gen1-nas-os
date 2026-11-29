#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
BUILD="$ROOT/scripts/wd-build-stick-image"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
BIN=$TMP/bin
CALLS=$TMP/calls
OUT=$TMP/golden-4g.img
mkdir -p "$BIN"
: > "$CALLS"
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -x "$BUILD" ] || fail "image builder missing or not executable"

printf 'fixture\n' > "$TMP/base.tar"
sha256sum "$TMP/base.tar" > "$TMP/base.tar.sha256"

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
make_stub tar 'mkdir -p "$WD_ROOT/etc" "$WD_ROOT/sbin" "$WD_ROOT/lib/modules/6.12.117-wdnas"; echo 12 > "$WD_ROOT/etc/debian_version"; printf "#!/bin/sh\n" > "$WD_ROOT/sbin/init"; chmod +x "$WD_ROOT/sbin/init"; : > "$WD_ROOT/lib/modules/6.12.117-wdnas/modules.dep"; echo "UUID=old / ext4 defaults 0 1" > "$WD_ROOT/etc/fstab"'
make_stub sfdisk 'exit 0'
make_stub losetup 'echo /dev/loop99'
make_stub mkfs.ext4 'exit 0'
make_stub sync 'exit 0'
make_stub wd-fix-fstab 'exit 0'
cat > "$BIN/7z" <<EOF
#!/bin/sh
echo "7z \$*" >> "$CALLS"
for a in "\$@"; do case "\$a" in *.7z) : > "\$a" ;; esac; done
EOF
chmod +x "$BIN/7z"
export WD_ROOT="$TMP/root"
export WD_FIX_FSTAB="$BIN/wd-fix-fstab"

PATH="$BIN:$PATH" sh "$BUILD" --tarball "$TMP/base.tar" --out "$OUT" --size 8M || fail "image build failed"
[ -f "$OUT" ] || fail "image not created"
[ -f "$OUT.sha256" ] || fail "digest sidecar missing"
grep -q '^sfdisk ' "$CALLS" || fail "partition table not written"
grep -q 'label: dos' "$ROOT/scripts/wd-build-stick-image" || fail "sfdisk script missing DOS label"
grep -q '2048,,83,\*' "$ROOT/scripts/wd-build-stick-image" || fail "sfdisk partition line wrong"
grep -q '^mkfs.ext4 .*rootfs' "$CALLS" || fail "ext4 label not set"
grep -q '/dev/loop99p1' "$CALLS" || fail "ext4 not written to partition"
grep -q '^losetup -d' "$CALLS" || fail "loop device not detached"
grep -q '^7z ' "$CALLS" || fail "7z archive not created"

echo "PASS: image builder"
