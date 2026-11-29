#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
PROBE="$ROOT/rescue/wd-root-probe"
KERNEL=6.12.117-wdnas
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

make_stick() {
  d=$1; uuid=$2
  mkdir -p "$d/etc" "$d/sbin" "$d/lib/modules/$KERNEL" "$d/etc/wd"
  echo 12 > "$d/etc/debian_version"
  printf '#!/bin/sh\nexit 0\n' > "$d/sbin/init"
  chmod +x "$d/sbin/init"
  : > "$d/lib/modules/$KERNEL/modules.dep"
  printf 'UUID=%s /srv/nas ext4 defaults,nofail 0 2\n' "$uuid" > "$d/etc/fstab"
}

make_stick "$TMP/stick-a" aaaa-1111
make_stick "$TMP/stick-b" bbbb-2222
echo 1 > "$TMP/stick-b/etc/wd/boot-priority"

OUT=$(sh "$PROBE" --root "$TMP/stick-a" --root "$TMP/stick-b" --kernel "$KERNEL") || fail "probe failed"
echo "$OUT" | grep -q '"valid":true' || fail "sticks not valid: $OUT"
echo "$OUT" | grep -q "\"selected\":\"$TMP/stick-b\"" || fail "priority not selected: $OUT"
grep -q 'aaaa-1111' "$TMP/stick-a/etc/fstab" || fail "stick A identity changed"
grep -q 'bbbb-2222' "$TMP/stick-b/etc/fstab" || fail "stick B identity changed"

echo "PASS: portable fingerprint"
