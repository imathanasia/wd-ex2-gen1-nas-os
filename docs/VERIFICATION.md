# Verification

## Pass 1 — scripted (2026-11-28)

Run from the repository root:

```sh
for t in tests/test-*.sh; do echo "== $t"; sh "$t"; done
```

Observed:

```text
== tests/test-boot-state.sh
PASS: 3 cases
== tests/test-build-paths.sh
PASS: build paths
== tests/test-doc-sync.sh
PASS: doc sync
== tests/test-docs-contract.sh
PASS: 5 cases
== tests/test-final-audit.sh
FAIL: VERIFICATION missing new tests
== tests/test-hardware-docs.sh
PASS: hardware readiness docs
== tests/test-installer.sh
PASS: 7 cases
== tests/test-password-ssh.sh
PASS: 3 cases
== tests/test-portable-fingerprint.sh
PASS: portable fingerprint
== tests/test-preflight-fixes.sh
PASS: preflight fixes
== tests/test-recovery-links.sh
PASS: recovery links
== tests/test-service-fixes.sh
PASS: service fixes
== tests/test-staging.sh
PASS: staging
== tests/test-storage-api.sh
PASS: 7 cases
== tests/test-storage-ui.sh
PASS: storage and .img wording
== tests/test-ui-v3.sh
PASS: ui v3
== tests/test-v2-audit.sh
PASS: v2 audit
== tests/test-wd-build-golden-rootfs.sh
/tmp/tmp.9VkercvTmy/out/wd-golden-20261129T141032Z.tar.xz
/tmp/tmp.9VkercvTmy/out2/wd-golden-20261129T141032Z.tar.xz
PASS: 7 cases
== tests/test-wd-build-overlay.sh
/tmp/tmp.Pp3hYGxyKl/uRamdisk-overlay
PASS: overlay builder
== tests/test-wd-build-stick-image.sh
/dev/loop99
/tmp/tmp.FOrrUPlSMQ/golden-4g.img
PASS: image builder
== tests/test-wd-fix-fstab.sh
PASS: 7 cases
== tests/test-wd-pcie-diag.sh
PASS: pcie diagnostics
== tests/test-wd-prepare-stick.sh
confirmation must be exactly ERASE
refusing non-disk device: /dev/nvme0n1
refusing non-disk device: /dev/sdb1
preparing /dev/sdb from /tmp/tmp.AMRk9CQIop/source.tar
not enough free space after extraction: 100 KiB
preparing /dev/sdb from /tmp/tmp.AMRk9CQIop/source.tar
missing /etc/debian_version
missing SHA-256 sidecar: /tmp/tmp.AMRk9CQIop/nosidecar.tar.sha256
PASS: 8 cases
== tests/test-wd-root-probe.sh
PASS: 7 cases
```

Additional syntax checks:

```sh
sh -n rescue/appliance-init
sh -n rescue/wd-root-probe
sh -n rescue/wd-boot-status
sh -n rescue/diagnose.sh
sh -n rescue/setup/cgi-bin/install
sh -n web/api/storage
```

All returned no output.

Final review fix pass added staging, boot-state, auth-header, URL-download,
golden-marker and device-validation tests; all are included in the suite above.

Covered by Pass 1:

- three identity-based root fstab forms are removed and comments preserved;
- golden image sets the documented password via a deterministic hash;
- candidate probe rejects missing init and wrong modules without mutating a
  read-only candidate;
- duplicate candidates resolve by boot priority;
- stick preparation refuses unsafe devices and low free space;
- installer enforces Basic auth, source allowlist, partition naming, dry run
  and existing-partition mode;
- storage API enforces auth, device whitelist and confirmation;
- password-only SSH has no `-s`, `-g` or `-w` in the appliance command.

## Pass 2 — hardware (2026-11-28)

Status: blocked, not claimed complete.

Reason: a cold-boot/no-serial Pass 2 record with a freshly written stick is still
missing. The live NAS previously booted a golden USB root and SSH/web worked,
but that was not the final written artifact from HEAD.

Required steps once the USB enumeration blocker is cleared:

1. Cold boot with golden stick A inserted; no serial used.
2. Confirm `http://<nas>/`, password SSH, `/storage.html` and
   `status=ok in /wd-state/boot-state.json`.
3. Power off, replace with golden stick B prepared with a different UUID;
   repeat the checks.
4. Insert a deliberately invalid rootfs; confirm setup mode with a readable
   `boot.reason`.
5. Add a data disk, format it as ext4 `LABEL=nas`, mount `/srv/nas`, verify the
   Storage page shows it.
6. Record exact commands and observed output here.

Pass 2 must be completed and recorded before this image is called
production-ready.
