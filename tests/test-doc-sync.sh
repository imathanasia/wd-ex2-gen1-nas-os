#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

if grep -q 'transmission-daemon.*minidlna.*failed' "$ROOT/AUDIT.md"; then fail "AUDIT still says core services failed"; fi
grep -q 'exim4' "$ROOT/AUDIT.md" || fail "AUDIT missing actual failed units"
grep -q '30 test scripts' "$ROOT/AUDIT.md" || fail "AUDIT test count stale"

grep -q '/wd-state/boot-state.json' "$ROOT/STATUS.md" || fail "STATUS missing live boot-state path"
if grep -q ':8098/status.json' "$ROOT/STATUS.md"; then fail "STATUS still points to setup-only 8098"; fi

grep -q '8081/api/status' "$ROOT/docs/UI.md" || fail "UI doc misses status API"
grep -q 'EX2-Gen1-v2' "$ROOT/PROJECT-NOTES.md" || fail "PROJECT-NOTES still v1"
grep -q 'v1.0.0 release' "$ROOT/docs/INSTALL-START-HERE.md" || fail "INSTALL release wording unclear"
grep -q '#0f141b' "$ROOT/docs/design/2026-11-29-ui-v3.md" || fail "design palette not synced to code"

echo "PASS: doc sync"
