#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
FIX="$ROOT/rescue/wd-service-fixes"
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -x "$FIX" ] || fail "service fix script missing or not executable"

mkdir -p "$TMP/etc/transmission-daemon" "$TMP/var/lib/transmission-daemon/.config/transmission-daemon" \
  "$TMP/var/lib/transmission-daemon/downloads" "$TMP/var/lib/minidlna" "$TMP/var/cache/minidlna" \
  "$TMP/var/lib/navidrome" "$TMP/etc/systemd/system"
printf 'root:x:0:0:root:/root:/bin/sh\nnas:x:1000:1000:nas:/home/nas:/bin/sh\nminidlna:x:107:107:minidlna:/var/lib/minidlna:/bin/false\n' > "$TMP/etc/passwd"
printf 'root:x:0:\nnas:x:1000:\nminidlna:x:107:\n' > "$TMP/etc/group"
printf '{"rpc-port":9091}\n' > "$TMP/etc/transmission-daemon/settings.json"
printf 'media_dir=A,/srv/nas/music\nfriendly_name=WD\n' > "$TMP/etc/minidlna.conf"

sh "$FIX" "$TMP" || fail "service fix script failed"

grep -q 'Environment=TRANSMISSION_HOME=/var/lib/transmission-daemon/.config/transmission-daemon' \
  "$TMP/etc/systemd/system/transmission-daemon.service.d/10-nas.conf" || fail "transmission override missing"
grep -q 'ConditionPathExists=/srv/nas/downloads' \
  "$TMP/etc/systemd/system/transmission-daemon.service.d/10-nas.conf" || fail "transmission condition missing"
grep -q '^db_dir=/var/cache/minidlna$' "$TMP/etc/minidlna.conf" || fail "minidlna db_dir wrong"
grep -q '^log_dir=/var/cache/minidlna$' "$TMP/etc/minidlna.conf" || fail "minidlna log_dir wrong"
grep -q 'ConditionPathExists=/srv/nas/music' \
  "$TMP/etc/systemd/system/minidlna.service.d/10-condition.conf" || fail "minidlna condition missing"

[ "$(stat -c %u "$TMP/var/lib/transmission-daemon/.config/transmission-daemon")" = 1000 ] || fail "transmission config ownership wrong"
[ "$(stat -c %u "$TMP/var/cache/minidlna")" = 107 ] || fail "minidlna cache ownership wrong"
[ "$(stat -c %u "$TMP/var/lib/navidrome")" = 1000 ] || fail "navidrome data ownership wrong"

grep -q 'wd-service-fixes' "$ROOT/scripts/wd-build-golden-rootfs" || fail "golden builder does not call service fixes"
grep -q 'wd-app-dirs' "$ROOT/scripts/wd-stage-assets" || fail "app dirs service not staged"

echo "PASS: service fixes"
