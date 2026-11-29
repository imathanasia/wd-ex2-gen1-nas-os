#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
BUILD=${BUILD:-$ROOT/scripts/wd-build-golden-rootfs}
FIX="$ROOT/scripts/wd-fix-fstab"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
KERNEL=6.12.117-wdnas
PASS=0

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

mkdir -p "$TMP/base/etc" "$TMP/base/sbin" "$TMP/base/lib/modules/$KERNEL" "$TMP/out"
echo 12 > "$TMP/base/etc/debian_version"
echo 'UUID=stale / ext4 defaults 0 1' > "$TMP/base/etc/fstab"
echo 'root:!:19000:0:99999:7:::' > "$TMP/base/etc/shadow"
printf 'root:x:0:0:root:/root:/bin/sh\nnas:x:1000:1000:nas:/home/nas:/bin/sh\nminidlna:x:107:107:minidlna:/var/lib/minidlna:/bin/false\n' > "$TMP/base/etc/passwd"
printf 'root:x:0:\nnas:x:1000:\nminidlna:x:107:\n' > "$TMP/base/etc/group"
printf '#!/bin/sh\nexit 0\n' > "$TMP/base/sbin/init"
chmod +x "$TMP/base/sbin/init"
: > "$TMP/base/lib/modules/$KERNEL/modules.dep"
tar -C "$TMP/base" -cf "$TMP/base.tar" .

"$BUILD" --source "$TMP/base.tar" --out "$TMP/out" || fail "builder exited non-zero"

OUT=$(find "$TMP/out" -name 'wd-golden-*.tar.xz' -type f | head -n 1)
[ -n "$OUT" ] || fail "no golden tarball emitted"
[ -f "$OUT.sha256" ] || fail "no sha256 sidecar"
WANT=$(cut -d' ' -f1 "$OUT.sha256")
GOT=$(sha256sum "$OUT" | cut -d' ' -f1)
[ "$WANT" = "$GOT" ] || fail "sha256 sidecar mismatch"
PASS=$((PASS + 1))

mkdir -p "$TMP/check"
tar -C "$TMP/check" -xf "$OUT"

if awk '$2 == "/" { found=1 } END { exit(found ? 0 : 1) }' "$TMP/check/etc/fstab"; then
  fail "golden fstab still has a root line"
fi
PASS=$((PASS + 1))

HASH=$(openssl passwd -6 -salt wd-ex2-golden wdnas2026)
grep -q "^root:$HASH:" "$TMP/check/etc/shadow" || fail "root password hash is not wdnas2026"
PASS=$((PASS + 1))

grep -q "$KERNEL" "$TMP/check/etc/wd/golden-version" || fail "golden-version missing kernel"
PASS=$((PASS + 1))

mkdir -p "$TMP/bin" "$TMP/out2"
REAL_OPENSSL=$(command -v openssl)
cat > "$TMP/bin/openssl" <<EOF
#!/bin/sh
for a in "\$@"; do
  [ "\$a" = wdnas2026 ] && exit 99
done
exec "$REAL_OPENSSL" "\$@"
EOF
chmod +x "$TMP/bin/openssl"
PATH="$TMP/bin:$PATH" "$BUILD" --source "$TMP/base.tar" --out "$TMP/out2" \
  || fail "password appeared in openssl argv"
PASS=$((PASS + 1))

mkdir -p "$TMP/badbase/etc" "$TMP/badbase/sbin" "$TMP/out3"
echo 12 > "$TMP/badbase/etc/debian_version"
printf '#!/bin/sh\n' > "$TMP/badbase/sbin/init"
chmod +x "$TMP/badbase/sbin/init"
echo 'UUID=stale / ext4 defaults 0 1' > "$TMP/badbase/etc/fstab"
tar -C "$TMP/badbase" -cf "$TMP/badbase.tar" .
if "$BUILD" --source "$TMP/badbase.tar" --out "$TMP/out3" >/dev/null 2>&1; then
  fail "golden builder accepted a base without modules"
fi
PASS=$((PASS + 1))

grep -q 'chown -R 0:0' "$BUILD" || fail "builder does not force root ownership"
PASS=$((PASS + 1))

echo "PASS: $PASS cases"
