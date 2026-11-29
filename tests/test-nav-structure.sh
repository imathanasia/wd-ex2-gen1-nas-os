#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

CSS="$ROOT/web/v3.css"
grep -q '^\.wdnav{' "$CSS" || fail "shared nav styles missing"
grep -q '^\.wdbrand{' "$CSS" || fail "shared brand style missing"
grep -q '^\.wdlinks{' "$CSS" || fail "shared link group style missing"

for page in storage recovery help; do
  F="$ROOT/web/$page.html"
  grep -q '<nav class="wdnav">' "$F" || fail "$page has no shared nav"
  grep -q 'class="wdbrand"' "$F" || fail "$page has no brand"
  grep -q 'class="wdlinks"' "$F" || fail "$page has no link group"
  for link in 'href="/"' 'href="/storage.html"' 'href="/recovery.html"' 'href="/help.html"'; do
    grep -q "$link" "$F" || fail "$page missing $link"
  done
  n=$(grep -o 'aria-current="page"' "$F" | wc -l | tr -d ' ')
  [ "$n" = 1 ] || fail "$page has $n active markers"
  grep -q "href=\"/$page.html\" aria-current=\"page\"" "$F" || fail "$page active marker wrong"
  if grep -q 'v3nav' "$F"; then fail "$page still has old nav markup"; fi
done

if grep -q 'nav{margin-left:auto' "$ROOT/web/help.html"; then fail "help nav still right-aligned"; fi
if grep -q 'class="topbar"' "$ROOT/web/help.html"; then fail "help still has custom topbar"; fi
grep -q 'the project repository' "$ROOT/web/help.html" || fail "help project link lost"

echo "PASS: nav structure"

