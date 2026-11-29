#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
STAGE="$ROOT/scripts/wd-stage-assets"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -x "$STAGE" ] || fail "staging helper missing or not executable"

mkdir -p "$TMP/appliance" "$TMP/golden"
sh "$STAGE" --mode appliance --target "$TMP/appliance" || fail "appliance staging failed"
for f in rescue/wd-root-probe rescue/wd-fix-fstab rescue/wd-boot-status rescue/wd-probe-reason rescue/wd-boot-state; do
  [ -x "$TMP/appliance/$f" ] || fail "appliance missing $f"
done

sh "$STAGE" --mode golden --target "$TMP/golden" || fail "golden staging failed"
for f in var/www/homer/storage.html var/www/cgi-bin/storage usr/local/sbin/wd-boot-status etc/systemd/system/wd-boot-status.service; do
  [ -f "$TMP/golden/$f" ] || fail "golden missing $f"
done
[ -L "$TMP/golden/etc/systemd/system/multi-user.target.wants/wd-boot-status.service" ] \
  || fail "boot status service not enabled"

for f in rescue/build-appliance.sh rescue/build-initramfs.sh scripts/wd-build-golden-rootfs rescue/setup/cgi-bin/install; do
  grep -q 'wd-stage-assets' "$ROOT/$f" || fail "$f does not stage new assets"
done

echo "PASS: staging"
