#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
PASS=0

fail() { echo "FAIL: $*" >&2; exit 1; }

LINE=$(grep -n 'dropbear -R' "$ROOT/rescue/appliance-init" | head -n 1 || true)
[ -n "$LINE" ] || fail "no dropbear command line found"
echo "$LINE" | grep -q -- '-R -p 22' || fail "dropbear flags wrong: $LINE"
if echo "$LINE" | grep -Eq -- '-s|-g|-w'; then fail "password login disabled: $LINE"; fi
PASS=$((PASS + 1))

grep -q 'openssl passwd' "$ROOT/scripts/wd-build-golden-rootfs" || fail "builder does not set a password hash"
grep -q 'wdnas2026' "$ROOT/scripts/wd-build-golden-rootfs" || fail "builder missing documented password"
PASS=$((PASS + 1))

grep -q 'dropbear -R -p 22' "$ROOT/rescue/init" || fail "rescue init still key-only"
grep -q 'wdnas2026' "$ROOT/docs/INSTALL-START-HERE.md" || fail "docs missing wdnas2026"
grep -q '"auth":"password"' "$ROOT/rescue/diagnose.sh" || fail "status missing ssh.auth=password"
grep -q '"root_login":"enabled"' "$ROOT/rescue/diagnose.sh" || fail "status missing root_login=enabled"
PASS=$((PASS + 1))

echo "PASS: $PASS cases"
