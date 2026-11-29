#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

R="$ROOT/README.md"
head -1 "$R" | grep -q '!\[.*\](docs/banner.png)' || fail "README banner missing"
grep -q '^## Screenshots' "$R" || fail "README gallery missing"
grep -q 'EX2-Gen1-v2' "$ROOT/docs/banner.html" || fail "banner source not v2"
if grep -q 'EX2-Gen1-v1' "$ROOT/docs/banner.html"; then fail "banner source still v1"; fi

for f in $(grep -o 'docs/screenshots/[^)]*\.png' "$R" | sort -u); do
  [ -f "$ROOT/$f" ] || fail "missing screenshot: $f"
done

echo "PASS: readme gallery"

