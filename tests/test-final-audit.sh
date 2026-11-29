#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

for f in web/recovery.html web/storage.html; do
  if grep -q 'flashable .img.*published in the latest release' "$ROOT/$f"; then fail "$f promises unpublished .img"; fi
  grep -q 'release-gate' "$ROOT/$f" || fail "$f missing pre-release wording"
done

grep -q '23 test scripts' "$ROOT/AUDIT.md" || fail "AUDIT test count stale"
grep -q '23 test scripts' "$ROOT/tests/test-doc-sync.sh" || fail "doc-sync test count stale"
grep -q 'test-doc-sync.sh' "$ROOT/docs/VERIFICATION.md" || fail "VERIFICATION missing new tests"
if grep -q 'no xHCI/Renesas endpoint' "$ROOT/docs/VERIFICATION.md"; then fail "VERIFICATION stale xHCI claim"; fi

grep -q 'dataset.port' "$ROOT/web/index.html" || fail "tile port not used for probing"
grep -q 'mode:"no-cors"' "$ROOT/web/index.html" || fail "port probe missing"
grep -q 'try{' "$ROOT/web/storage.html" || fail "storage refresh lacks try/catch"
grep -q 'Could not load report' "$ROOT/web/storage.html" || fail "storage refresh error message missing"
grep -q 'degraded' "$ROOT/web/deck.js" || fail "boot signal does not show degraded"

for f in docs/github-preview.html docs/banner.html docs/campaign-en.html docs/campaign-pl.html; do
  if grep -q 'EX2-Gen1-v1' "$ROOT/$f"; then fail "$f still v1"; fi
done

echo "PASS: final audit fixes"
