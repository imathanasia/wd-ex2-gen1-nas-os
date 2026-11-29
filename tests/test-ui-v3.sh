#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

for f in web/v3.css web/deck.js web/signal-field.js web/icons.svg; do
  [ -f "$ROOT/$f" ] || fail "$f missing"
done

grep -q 'href="/v3.css"' "$ROOT/web/index.html" || fail "dashboard missing v3.css"
grep -q 'id="deck-toggle"' "$ROOT/web/index.html" || fail "deck toggle missing"
grep -q 'id="deck"' "$ROOT/web/index.html" || fail "deck markup missing"
grep -q 'id="signal-field"' "$ROOT/web/index.html" || fail "signal canvas missing"
grep -q 'src="/deck.js"' "$ROOT/web/index.html" || fail "deck script missing"
grep -q 'src="/signal-field.js"' "$ROOT/web/index.html" || fail "signal script missing"
grep -q 'icons.svg#i-drive' "$ROOT/web/index.html" || fail "local icons unused"

grep -q 'prefers-reduced-motion' "$ROOT/web/v3.css" || fail "reduced motion missing"
grep -q '.orbit' "$ROOT/web/v3.css" || fail "orbit styles missing"
grep -q '.capacity' "$ROOT/web/v3.css" || fail "capacity styles missing"
grep -q "fetch('/status.json'" "$ROOT/web/deck.js" || fail "deck does not read status"
grep -q "fetch('/diag.json'" "$ROOT/web/deck.js" || fail "deck does not read diag"
grep -q "getContext('webgl'" "$ROOT/web/signal-field.js" || fail "signal field not WebGL"
grep -q 'prefers-reduced-motion' "$ROOT/web/signal-field.js" || fail "WebGL lacks reduced motion guard"

for f in web/storage.html web/recovery.html web/help.html; do
  grep -q 'v3.css' "$ROOT/$f" || fail "$f missing v3.css"
done

for f in v3.css deck.js signal-field.js icons.svg; do
  grep -q "web/$f" "$ROOT/scripts/wd-stage-assets" || fail "$f not staged"
done

grep -q 'data-deck-open' "$ROOT/web/index.html" || fail "no visible in-page deck entry"
grep -q 'id="ops-summary"' "$ROOT/web/index.html" || fail "ops summary missing"
grep -q 'wd-deck-open' "$ROOT/web/deck.js" || fail "deck does not emit open event"
grep -q "querySelectorAll('\\[data-deck-open\\]')" "$ROOT/web/deck.js" || fail "deck buttons not wired"
grep -q 'wd-deck-open' "$ROOT/web/signal-field.js" || fail "WebGL does not listen for deck events"
grep -q 'wd-deck-close' "$ROOT/web/signal-field.js" || fail "WebGL does not stop on close"
grep -q 'if (!reduce && raf)' "$ROOT/web/signal-field.js" || fail "WebGL loop unguarded"
grep -q 'stateClass' "$ROOT/web/deck.js" || fail "history does not use state classes"
grep -q 'inactive' "$ROOT/web/deck.js" || fail "inactive services not classified"
grep -q 'ops-card' "$ROOT/web/v3.css" || fail "ops card styles missing"

grep -q 'id="launch-status"' "$ROOT/web/index.html" || fail "launch status region missing"
grep -q 'data-launch-unit' "$ROOT/web/index.html" || fail "tiles not marked launchable"
grep -q 'Starting' "$ROOT/web/index.html" || fail "starting state missing"
grep -q 'waitForUnit' "$ROOT/web/index.html" || fail "service start polling missing"
grep -q '.tile.starting' "$ROOT/web/v3.css" || fail "starting animation missing"

echo "PASS: ui v3"
