#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

G="$ROOT/docs/INSTALL-START-HERE.md"
grep -q 'First install on a stock box' "$G" || fail "first-install section missing"
for token in '3.3 V' 'JP2' 'leave unconnected' 'tftp 0xa00000' \
             'nand write 0xa00000 0x500000' '0xdd00000' 'Marvell>>'; do
  grep -q "$token" "$G" || fail "install guide missing $token"
done
if grep -q 'root=PARTUUID=' "$G"; then fail "install guide pins root by PARTUUID"; fi

for img in serial-three-wires.png jp2-location.png gisab-jp2-crop.png jp2-wiring.png; do
  grep -q "images/$img" "$G" || fail "install guide missing $img"
  [ -f "$ROOT/docs/images/$img" ] || fail "missing image docs/images/$img"
done

grep -q 'gisab/WDMC-Ex2' "$ROOT/docs/IMAGE-CREDITS.md" || fail "board photo credit missing"
grep -q 'Apache-2.0' "$ROOT/docs/IMAGE-CREDITS.md" || fail "photo licence missing"
grep -q 'INSTALL-START-HERE.md' "$ROOT/docs/RECOVERY.md" || fail "recovery doc does not link first install"
grep -q 'Serial is required once' "$ROOT/docs/PRODUCTION-RUNBOOK.md" || fail "runbook still hides first-install serial"
grep -q 'PCB photos' "$ROOT/README.md" || fail "README does not point to PCB photos"

echo "PASS: first-install docs"

