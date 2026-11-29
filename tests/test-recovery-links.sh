#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

for url in \
  'https://github.com/imathanasia/wd-ex2-gen1-nas-os' \
  'https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/tag/v1.0.0' \
  'wd-release-final-20261118T013725Z.tar.xz'; do
  grep -q "$url" "$ROOT/rescue/setup/index.html" || fail "setup UI missing $url"
done

grep -q 'releases/tag/v1.0.0' "$ROOT/README.md" || fail "README missing release link"
grep -q 'releases/tag/v1.0.0' "$ROOT/docs/RECOVERY.md" || fail "RECOVERY missing release link"

echo "PASS: recovery links"
