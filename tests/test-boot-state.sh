#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
STATE_TOOL="$ROOT/rescue/wd-boot-state"
REASON_TOOL="$ROOT/rescue/wd-probe-reason"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
STATE=$TMP/boot-state.json
export WD_BOOT_STATE_PATH="$STATE"
PASS=0
fail() { echo "FAIL: $*" >&2; exit 1; }

for i in 1 2 3; do sh "$STATE_TOOL" pending /dev/sdb1; done
[ "$(sh "$STATE_TOOL" count)" = 3 ] || fail "pending count did not reach 3"
[ "$(sh "$STATE_TOOL" stage)" = pending ] || fail "stage not pending"
sh "$STATE_TOOL" ok /dev/sdb1
[ "$(sh "$STATE_TOOL" count)" = 0 ] || fail "ok did not clear count"
[ "$(sh "$STATE_TOOL" stage)" = ok ] || fail "stage not ok"
PASS=$((PASS + 1))

REASON=$(printf '%s' '{"valid":false,"reason":"wrong-modules"}' | sh "$REASON_TOOL")
[ "$REASON" = wrong-modules ] || fail "reason parse failed: $REASON"
PASS=$((PASS + 1))

grep -q 'wd-probe-reason' "$ROOT/rescue/appliance-init" || fail "appliance does not parse probe reason"
grep -q 'wd-boot-state pending' "$ROOT/rescue/appliance-init" || fail "appliance does not record pending"
grep -q 'wd-boot-state' "$ROOT/rescue/wd-boot-status" || fail "boot status does not write ok"
grep -q 'wd-boot-state stage' "$ROOT/rescue/diagnose.sh" || fail "diagnose does not read boot stage"
grep -q 'candidates' "$ROOT/rescue/diagnose.sh" || fail "diagnose does not publish candidates"
grep -q '/log' "$ROOT/rescue/appliance-init" || fail "appliance does not expose /log"
grep -q '/health' "$ROOT/rescue/appliance-init" || fail "appliance does not expose /health"
PASS=$((PASS + 1))

echo "PASS: $PASS cases"
