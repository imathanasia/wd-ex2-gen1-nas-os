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
for f in rescue/wd-root-probe rescue/wd-fix-fstab rescue/wd-boot-status rescue/wd-probe-reason rescue/wd-boot-state scripts/wd-stage-assets; do
  [ -x "$TMP/appliance/$f" ] || fail "appliance missing $f"
done

mkdir -p "$TMP/golden/var/www/homer"
printf '<html><body><div class="top"><button class="iconbtn" id="theme">theme</button></div>dashboard</body></html>\n' > "$TMP/golden/var/www/homer/index.html"
sh "$STAGE" --mode golden --target "$TMP/golden" || fail "golden staging failed"
grep -q 'storage.html' "$TMP/golden/var/www/homer/index.html" || fail "dashboard has no storage link"
grep -q 'recovery.html' "$TMP/golden/var/www/homer/index.html" || fail "dashboard has no recovery link"
for f in var/www/homer/storage.html var/www/homer/recovery.html var/www/homer/cgi-bin/storage.cgi usr/local/sbin/wd-boot-status usr/local/sbin/wd-boot-state usr/local/sbin/wd-motd usr/local/sbin/wd-app-dirs etc/systemd/system/wd-boot-status.service etc/systemd/system/wd-ssh-hostkeys.service etc/systemd/system/wd-app-dirs.service etc/lighttpd/conf-available/99-wd-storage.conf etc/nfs.conf.d/99-nfs2root.conf; do
  [ -f "$TMP/golden/$f" ] || fail "golden missing $f"
done
for s in wd-boot-status.service wd-ssh-hostkeys.service wd-app-dirs.service; do
  [ -L "$TMP/golden/etc/systemd/system/multi-user.target.wants/$s" ] || fail "$s not enabled"
done

for f in rescue/build-appliance.sh rescue/build-initramfs.sh scripts/wd-build-golden-rootfs rescue/setup/cgi-bin/install; do
  grep -q 'wd-stage-assets' "$ROOT/$f" || fail "$f does not stage new assets"
done

echo "PASS: staging"
