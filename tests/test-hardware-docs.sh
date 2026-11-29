#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -f "$ROOT/docs/HARDWARE-DIAGNOSTICS.md" ] || fail "hardware diagnostics doc missing"
grep -q 'WT69P3' "$ROOT/docs/MCU.md" || fail "MCU doc still has old model"
grep -q 'scripts/wd-pcie-diag' "$ROOT/docs/HARDWARE-DIAGNOSTICS.md" || fail "diagnostics doc missing script"
grep -q 'scripts/wd-build-overlay' "$ROOT/docs/HARDWARE-DIAGNOSTICS.md" || fail "diagnostics doc missing overlay builder"
grep -q 'HARDWARE-DIAGNOSTICS.md' "$ROOT/README.md" || fail "README missing diagnostics link"

echo "PASS: hardware readiness docs"
