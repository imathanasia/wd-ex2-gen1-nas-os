#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
FIX="$ROOT/scripts/wd-fix-fstab"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
PASS=0

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_no_root() {
  file=$1
  if awk '$2 == "/" { found=1 } END { exit(found ? 0 : 1) }' "$file"; then
    fail "$file still has a root line"
  fi
  PASS=$((PASS + 1))
}

run_case() {
  name=$1
  body=$2
  printf '%s\n' "$body" > "$TMP/$name"
  sh "$FIX" "$TMP/$name" || fail "$name: helper exited non-zero"
}

run_case A 'UUID=1111-2222 / ext4 defaults,noatime 0 1'
assert_no_root "$TMP/A"

run_case B 'PARTUUID=abcd-01 / ext4 defaults,noatime 0 1'
assert_no_root "$TMP/B"

run_case C 'LABEL=rootfs / ext4 defaults,noatime 0 1'
assert_no_root "$TMP/C"

run_case D 'LABEL=nas /srv/nas ext4 defaults 0 2'
grep -q 'nofail,x-systemd.device-timeout=60s' "$TMP/D" || fail "D: missing nofail/timeout"
grep -q '^LABEL=nas /srv/nas ext4 ' "$TMP/D" || fail "D: data line changed too much"
PASS=$((PASS + 1))

run_case E '# / was on UUID=1111-2222 during installation'
grep -q '^# / was on UUID=1111-2222' "$TMP/E" || fail "E: comment line was removed"
PASS=$((PASS + 1))

run_case F 'UUID=auto-root / auto defaults 0 1'
assert_no_root "$TMP/F"
PASS=$((PASS + 1))

run_case G 'LABEL=nas /srv/nas ext4 defaults,nofail,x-systemd.device-timeout=10s 0 2'
grep -q 'nofail,x-systemd.device-timeout=60s' "$TMP/G" || fail "G: old timeout not upgraded"
if grep -q 'device-timeout=10s' "$TMP/G"; then fail "G: stale 10s remains"; fi
if grep -q ',,' "$TMP/G"; then fail "G: duplicate comma in options"; fi
PASS=$((PASS + 1))

echo "PASS: $PASS cases"
