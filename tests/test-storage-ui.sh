#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
F="$ROOT/web/storage.html"
fail() { echo "FAIL: $*" >&2; exit 1; }

grep -q 'flashable .img' "$F" || fail "storage page does not lead with .img"
grep -q 'id="empty-state"' "$F" || fail "storage empty state missing"
grep -q 'id="show-pass"' "$F" || fail "password reveal missing"
grep -q '<dialog' "$F" || fail "destructive confirmation dialog missing"
grep -q 'id="confirm-go"' "$F" || fail "dialog action button missing"
grep -q 'Working' "$F" || fail "dialog working state missing"
grep -q 'Error:' "$F" || fail "dialog error state missing"
grep -q 'textContent' "$F" || fail "unsafe innerHTML injection remains"
grep -q 'default-credential' "$F" || fail "default credential hint missing"

for f in README.md docs/RECOVERY.md docs/INSTALL-START-HERE.md docs/USB-INSTALL-CHECKLIST.md STATUS.md AUDIT.md; do
  grep -q 'flashable .img' "$ROOT/$f" || fail "$f does not mention flashable .img"
done

echo "PASS: storage and .img wording"
