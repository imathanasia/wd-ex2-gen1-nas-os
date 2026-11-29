#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
PASS=0
fail() { echo "FAIL: $*" >&2; exit 1; }

for f in README.md docs/INSTALL-START-HERE.md docs/INSTALLER.md docs/USB-INSTALL-CHECKLIST.md docs/START-PL.md; do
  [ -f "$ROOT/$f" ] || continue
  if grep -q 'PARTUUID=' "$ROOT/$f"; then fail "$f still contains PARTUUID="; fi
done
PASS=$((PASS + 1))

grep -q 'wdnas2026' "$ROOT/README.md" || fail "README missing wdnas2026"
grep -qi 'seller' "$ROOT/README.md" || fail "README missing seller-side first flash note"
grep -q 'wd-release-final-20261118T013725Z.tar.xz' "$ROOT/README.md" || fail "README missing actual release asset name"
PASS=$((PASS + 1))

for key in 'candidates' 'selected' 'reason'; do
  grep -q "\"$key\"" "$ROOT/docs/RESCUE.md" || fail "RESCUE.md missing boot.$key in JSON"
done
PASS=$((PASS + 1))

[ -f "$ROOT/docs/START-PL.md" ] || fail "START-PL.md missing"
grep -qi 'rozpak' "$ROOT/docs/START-PL.md" || fail "START-PL.md missing unpack flow"
PASS=$((PASS + 1))

[ -f "$ROOT/docs/VERIFICATION.md" ] || fail "VERIFICATION.md missing"
grep -q 'Pass 1' "$ROOT/docs/VERIFICATION.md" || fail "VERIFICATION.md missing Pass 1"
grep -q 'Pass 2' "$ROOT/docs/VERIFICATION.md" || fail "VERIFICATION.md missing Pass 2"
grep -Eq '2026-[0-9]{2}-[0-9]{2}' "$ROOT/docs/VERIFICATION.md" || fail "VERIFICATION.md missing dates"
PASS=$((PASS + 1))

echo "PASS: $PASS cases"
