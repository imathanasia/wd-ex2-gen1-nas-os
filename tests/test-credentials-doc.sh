#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

HELP="$ROOT/web/help.html"
README="$ROOT/README.md"
SEC="$ROOT/docs/SECURITY.md"
GUIDE="$ROOT/docs/INSTALL-START-HERE.md"

for token in wdnas2026 WdNas2026Admin WdNasGuard2026 WdNasControl2026 \
              Transmission Copyparty Navidrome Glances; do
  for f in "$HELP" "$README" "$SEC" "$GUIDE"; do
    grep -q "$token" "$f" || fail "$(basename "$f") missing $token"
  done
done

grep -q 'Default logins' "$HELP" || fail "help credentials section missing"
grep -q '/help.html' "$README" || fail "README does not point to help page"
grep -q 'docs/SECURITY.md' "$README" || fail "README does not point to security doc"
grep -q 'No shipped password' "$SEC" || fail "security doc omits services without defaults"

echo "PASS: credentials docs"

