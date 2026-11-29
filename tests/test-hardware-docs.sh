#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -f "$ROOT/docs/HARDWARE-DIAGNOSTICS.md" ] || fail "hardware diagnostics doc missing"
grep -q 'WT69P3' "$ROOT/docs/MCU.md" || fail "MCU doc still has old model"
grep -q 'scripts/wd-pcie-diag' "$ROOT/docs/HARDWARE-DIAGNOSTICS.md" || fail "diagnostics doc missing script"
grep -q 'scripts/wd-build-overlay' "$ROOT/docs/HARDWARE-DIAGNOSTICS.md" || fail "diagnostics doc missing overlay builder"
grep -q 'HARDWARE-DIAGNOSTICS.md' "$ROOT/README.md" || fail "README missing diagnostics link"
grep -q 'wd-build-stick-image' "$ROOT/docs/INSTALL-START-HERE.md" || fail "install docs missing image builder"
grep -q 'github.com/imathanasia/wd-ex2-gen1-nas-os' "$ROOT/web/recovery.html" || fail "recovery page missing repo link"
grep -q 'releases/tag/v1.0.0' "$ROOT/web/recovery.html" || fail "recovery page missing release link"
grep -q 'recovery.html' "$ROOT/web/storage.html" || fail "storage page missing recovery link"
grep -q '/cgi-bin/storage' "$ROOT/web/storage.html" || fail "storage page uses wrong API path"
if grep -q 'blob/main/docs/HARDWARE-DIAGNOSTICS.md' "$ROOT/web/recovery.html"; then fail "recovery page has an unpublished doc link"; fi

echo "PASS: hardware readiness docs"
