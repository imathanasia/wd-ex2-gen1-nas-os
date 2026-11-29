#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

for f in scripts/wd-fix-fstab scripts/wd-build-golden-rootfs \
         rescue/setup/cgi-bin/install web/api/storage \
         docs/USB-INSTALL-CHECKLIST.md docs/INSTALLER.md \
         docs/PRODUCTION-RUNBOOK.md; do
  grep -q 'device-timeout=60s' "$ROOT/$f" || fail "$f missing 60s timeout"
  if grep -q 'device-timeout=10s' "$ROOT/$f"; then fail "$f still has 10s timeout"; fi
done

grep -q 'md0.*20s\|20 s' "$ROOT/NOTES.md" || fail "timeout rationale not recorded in notes"

echo "PASS: fstab timeout"

