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
== tests/test-docs-contract.sh
PASS: 5 cases
== tests/test-hardware-docs.sh
PASS: hardware readiness docs
== tests/test-installer.sh
PASS: 7 cases
== tests/test-password-ssh.sh
PASS: 3 cases
== tests/test-portable-fingerprint.sh
PASS: portable fingerprint
== tests/test-staging.sh
PASS: staging
== tests/test-storage-api.sh
PASS: 5 cases
== tests/test-wd-build-golden-rootfs.sh
PASS: 6 cases
== tests/test-wd-build-overlay.sh
PASS: overlay builder
== tests/test-wd-fix-fstab.sh
PASS: 7 cases
== tests/test-wd-pcie-diag.sh
PASS: pcie diagnostics
== tests/test-wd-prepare-stick.sh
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

Reason: the NAS in setup mode shows no xHCI/Renesas endpoint and no `/dev/sdb`
or `/dev/sdc`. PCIe rescan and `reset_subordinate` did not recover it. With no
visible flash drive, boot-manager hardware acceptance cannot pass.

Required steps once the USB enumeration blocker is cleared:

1. Cold boot with golden stick A inserted; no serial used.
2. Confirm `http://<nas>/`, password SSH, `/storage.html` and
   `boot.reason=ok`.
3. Power off, replace with golden stick B prepared with a different UUID;
   repeat the checks.
4. Insert a deliberately invalid rootfs; confirm setup mode with a readable
   `boot.reason`.
5. Add a data disk, format it as ext4 `LABEL=nas`, mount `/srv/nas`, verify the
   Storage page shows it.
6. Record exact commands and observed output here.

Pass 2 must be completed and recorded before this image is called
production-ready.
