#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

for f in rescue/build-appliance.sh rescue/build-appliance-initramfs.sh rescue/build-appliance-boot.sh rescue/build-rescue-kernel.sh; do
  if grep -q 'WD_BUILD=${WD_BUILD:-/' "$ROOT/$f"; then fail "$f hardcodes an absolute WD_BUILD default"; fi
done

grep -q 'WD_BUILD=' "$ROOT/rescue/build-appliance.sh" || fail "build-appliance.sh missing WD_BUILD"
grep -q 'REPO=' "$ROOT/rescue/build-appliance.sh" || fail "build-appliance.sh missing REPO"
grep -q 'KERNEL_SOURCE_MISSING' "$ROOT/rescue/build-appliance-initramfs.sh" || fail "missing preflight message"

echo "PASS: build paths"
