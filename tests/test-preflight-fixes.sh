#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }

grep -q '99-nfs2root.conf' "$ROOT/scripts/wd-stage-assets" || fail "NFS mitigation not staged"
grep -q 'vers4.1=n' "$ROOT/rescue/nfs2root.conf" || fail "NFS mitigation config missing"
[ -f "$ROOT/docs/SECURITY.md" ] || fail "SECURITY.md missing"

if grep -q '</label><span\|<label data-i18n=confirmlbl>' "$ROOT/rescue/setup/index.html"; then fail "setup label still malformed"; fi
grep -q 'id=src' "$ROOT/rescue/setup/index.html" || fail "setup UI missing source input"
grep -q 'src:document' "$ROOT/rescue/setup/index.html" || fail "setup UI does not send src"
grep -q 'overflow-y:auto' "$ROOT/rescue/setup/index.html" || fail "setup UI mobile scroll missing"
grep -q 'Wrong user/password' "$ROOT/rescue/setup/index.html" || fail "setup UI missing 401 message"

grep -q '/cgi-bin/storage.cgi' "$ROOT/web/storage.html" || fail "storage UI uses wrong CGI path"
if grep -q 'value) refresh' "$ROOT/web/storage.html"; then fail "storage UI refreshes with blank password"; fi
grep -q 'sd\[a-z\]\[0-9\]' "$ROOT/web/api/storage" || fail "storage API rejects partitions"
grep -q 'homer/cgi-bin/storage.cgi' "$ROOT/scripts/wd-stage-assets" || fail "CGI staged outside docroot"
grep -q '99-wd-storage.conf' "$ROOT/scripts/wd-stage-assets" || fail "lighttpd CGI config not staged"
[ -f "$ROOT/rescue/lighttpd-wd-storage.conf" ] || fail "lighttpd config source missing"

grep -q 'mandatory' "$ROOT/docs/INSTALLER.md" || fail "installer docs do not say sidecar mandatory"
grep -q 'rootfs.tar.xz.sha256' "$ROOT/docs/INSTALL-START-HERE.md" || fail "install docs missing rename step"

echo "PASS: preflight fixes"
