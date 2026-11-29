#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

if grep -q '<a href="storage.html">Storage</a> <a href="recovery.html">Recovery</a></body>' \
  "$ROOT/scripts/wd-stage-assets"; then fail "raw dashboard links still injected"; fi
grep -q 'iconbtn.*storage.html' "$ROOT/scripts/wd-stage-assets" || fail "dashboard storage button not staged"
grep -q 'iconbtn.*recovery.html' "$ROOT/scripts/wd-stage-assets" || fail "dashboard recovery button not staged"
grep -q 'web/help.html' "$ROOT/scripts/wd-stage-assets" || fail "help page not staged"

[ -f "$ROOT/web/help.html" ] || fail "web/help.html missing"
grep -q 'wdnas2026' "$ROOT/web/help.html" || fail "help page has stale password"
grep -q 'storage.html' "$ROOT/web/help.html" || fail "help page missing storage link"
grep -q 'recovery.html' "$ROOT/web/help.html" || fail "help page missing recovery link"

if grep -q 'Do not guess URLs' "$ROOT/web/recovery.html"; then fail "unprofessional recovery text remains"; fi
for f in README.md docs/RECOVERY.md docs/INSTALL-START-HERE.md web/recovery.html web/storage.html rescue/setup/index.html; do
  grep -q 'releases/latest' "$ROOT/$f" || fail "$f missing releases/latest link"
done

grep -q 'EX2-Gen1-v2' "$ROOT/rescue/setup/index.html" || fail "setup UI still v1"
grep -q 'EX2-Gen1-v2' "$ROOT/docs/banner.html" || fail "banner still v1"
grep -q 'alexpage.de' "$ROOT/docs/INSTALL-START-HERE.md" || fail "USB Image Tool not mentioned"
if grep -q '192.168.1.22' "$ROOT/web/help.html"; then fail "help page hardcodes IP"; fi
grep -q 'location.hostname' "$ROOT/web/help.html" || fail "help page does not use live hostname"
if grep -q 'NAND images' "$ROOT/web/help.html"; then fail "help page still has irrelevant backup text"; fi
if grep -q '320 GB' "$ROOT/web/help.html"; then fail "help page hardcodes disk size"; fi
if grep -q 'root</code> / <code>1234' "$ROOT/web/help.html"; then fail "help page still exposes old SSH password"; fi

echo "PASS: v2 audit"
