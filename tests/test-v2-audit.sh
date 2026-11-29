#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

grep -q 'web/index.html' "$ROOT/scripts/wd-stage-assets" || fail "dashboard source not staged"
grep -q 'web/help.html' "$ROOT/scripts/wd-stage-assets" || fail "help page not staged"
grep -q 'id="nas-tools"' "$ROOT/web/index.html" || fail "dashboard NAS tools card missing"
grep -q 'href="/storage.html"' "$ROOT/web/index.html" || fail "dashboard storage link missing"
grep -q 'href="/recovery.html"' "$ROOT/web/index.html" || fail "dashboard recovery link missing"
grep -q 'href="/help.html"' "$ROOT/web/index.html" || fail "dashboard help link missing"
if grep -q '"Toggles","8081"' "$ROOT/web/index.html"; then fail "dashboard still has 8081 tile"; fi

[ -f "$ROOT/web/help.html" ] || fail "web/help.html missing"
grep -q 'wdnas2026' "$ROOT/web/help.html" || fail "help page has stale password"
grep -q 'storage.html' "$ROOT/web/help.html" || fail "help page missing storage link"
grep -q 'recovery.html' "$ROOT/web/help.html" || fail "help page missing recovery link"

if grep -q 'Do not guess URLs' "$ROOT/web/recovery.html"; then fail "unprofessional recovery text remains"; fi
for f in README.md docs/RECOVERY.md docs/INSTALL-START-HERE.md web/recovery.html web/storage.html rescue/setup/index.html; do
  grep -q 'releases/latest' "$ROOT/$f" || fail "$f missing releases/latest link"
done

grep -q 'EX2-Gen1-v2' "$ROOT/rescue/setup/index.html" || fail "setup UI still v1"
grep -q 'alexpage.de' "$ROOT/docs/INSTALL-START-HERE.md" || fail "USB Image Tool not mentioned"
if grep -q '192.168.1.22' "$ROOT/web/help.html"; then fail "help page hardcodes IP"; fi
grep -q 'location.hostname' "$ROOT/web/help.html" || fail "help page does not use live hostname"
if grep -q 'NAND images' "$ROOT/web/help.html"; then fail "help page still has irrelevant backup text"; fi
if grep -q '320 GB' "$ROOT/web/help.html"; then fail "help page hardcodes disk size"; fi
if grep -q 'root</code> / <code>1234' "$ROOT/web/help.html"; then fail "help page still exposes old SSH password"; fi

echo "PASS: v2 audit"
