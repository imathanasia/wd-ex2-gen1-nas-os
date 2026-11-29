#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

CSS="$ROOT/web/v3.css"
ST="$ROOT/web/storage.html"

grep -q 'color-scheme:dark' "$CSS" || fail "no dark color-scheme in v3.css"
grep -q 'html\[data-theme="light"\]{color-scheme:light}' "$CSS" || fail "light color-scheme missing"
grep -q 'body\.v3-subpage{margin:0;background:var(--ink);color:var(--text)}' "$CSS" || fail "subpage base background missing"
grep -q '<body class="v3-subpage">' "$ST" || fail "storage page not scoped to subpage base"
if grep -q '<body class="v3-subpage">' "$ROOT/web/index.html"; then fail "dashboard body wrongly scoped as subpage"; fi
grep -q 'localStorage.getItem("wd-theme")' "$ST" || fail "storage theme not restored"
grep -q 'localStorage.setItem("wd-theme",v)' "$ST" || fail "storage theme not persisted"

echo "PASS: subpage theme"

