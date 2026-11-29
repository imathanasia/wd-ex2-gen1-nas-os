# Portable Golden Image Implementation Plan

> **For implementers:** REQUIRED: execute task-by-task with review. Steps use
> checkbox (`- [x]`) syntax for tracking.

**Goal:** Make any ext4 flash drive with the golden rootfs boot without serial,
UUID, PARTUUID, or SSH keys, and add the validation, status, preparation,
installer, recovery, and storage-manager pieces needed to call it production
ready.

**Architecture:** A portable fstab helper removes identity from `/`. A golden
image builder produces a deterministic release tarball. The NAND boot manager
becomes the default boot path, validates candidates, records boot state, and
publishes decisions in the backchannel. An offline hypervisor script prepares
sticks; the setup installer and dashboard are improved around the same rules.

**Tech Stack:** POSIX sh / BusyBox ash, Debian 12 armhf, systemd, Dropbear,
lighttpd + busybox httpd CGI, ext4/MBR, U-Boot, NAND UBIFS.

**Spec:** `docs/design/2026-11-28-portable-nas-design.md`

## Global Constraints

- Kernel version is exactly `6.12.117-wdnas`; modules path is
  `/lib/modules/6.12.117-wdnas`.
- Root SSH credential is exactly `root` / `wdnas2026` in normal OS and rescue.
- Web/storage admin credential is exactly `admin` / `WdNasControl2026`.
- `/etc/fstab` must contain no `UUID=`, `PARTUUID=`, or `LABEL=` entry for `/`.
- Data mounts must include `nofail,x-systemd.device-timeout=10s`.
- Shipped U-Boot default must be `bootcmd=run wdnandos`; no `root=PARTUUID=...`
  in the normal boot path.
- No serial action is part of the newbie flow.
- No kernel rebuild, no mtd6 write, no private keys, MACs, serials, or
  private docs in public files.
- Every generated tarball has a `.sha256` sidecar; installer/prep must verify it.
- Boot-state path in the installed OS is `/wd-state/boot-state.json`.
- Preparation must leave at least 128 MiB free after extraction; 8 GB sticks are
  recommended, 4 GB accepted only if this check passes.

## Review Focus

- A stick with a different UUID/label but correct rootfs must boot: pinned by
  Task 2's two-stub fingerprint test and Task 8's hardware pass.
- Two valid sticks must produce one deterministic winner: pinned by Task 3's
  duplicate-candidate test.
- A stick with missing modules or missing init must enter setup with a readable
  reason: pinned by Task 3's invalid-candidate test.
- A tarball copied from the old live system must not keep its old password or
  UUID root line: pinned by Task 2's golden-builder test.
- A missing data disk must not drop systemd into emergency mode: pinned by
  Task 1's `nofail`/timeout test.

---

### Task 1: Portable fstab helper

**Files:**
- Create: `scripts/wd-fix-fstab`
- Test: `tests/test-wd-fix-fstab.sh`

**Interfaces:**
- Consumes: an fstab path.
- Produces: `wd-fix-fstab <path>`; exit 0 on success, exit 1 with message on
  missing path or unwritable file. Rewrites the file atomically in place.

- [x] **Step 1: Write the failing test**

Create `tests/test-wd-fix-fstab.sh` with these cases:
- fixture A contains
  `UUID=1111-2222 / ext4 defaults,noatime 0 1`; after the call it must not
  contain a line whose second field is `/`.
- fixture B contains
  `PARTUUID=abcd-01 / ext4 defaults,noatime 0 1`; same assertion.
- fixture C contains
  `LABEL=rootfs / ext4 defaults,noatime 0 1`; same assertion.
- fixture D contains
  `LABEL=nas /srv/nas ext4 defaults 0 2`; after the call that line must include
  `nofail,x-systemd.device-timeout=10s`.

- [x] **Step 2: Run test to verify it fails**

Run: `sh tests/test-wd-fix-fstab.sh`
Expected: FAIL because `scripts/wd-fix-fstab` does not exist.

- [x] **Step 3: Implement `scripts/wd-fix-fstab`**

Write a POSIX sh script that:
- requires exactly one argument;
- rewrites via a temporary file in the same directory and `mv`;
- removes any line whose second whitespace-separated field is `/`;
- appends `nofail,x-systemd.device-timeout=10s` to every non-root ext4/data
  line that lacks either option;
- preserves all other lines and trailing newlines.

- [x] **Step 4: Run test to verify it passes**

Run: `sh tests/test-wd-fix-fstab.sh`
Expected: PASS with all four cases reported.

- [x] **Step 5: Commit**

```bash
git add scripts/wd-fix-fstab tests/test-wd-fix-fstab.sh
git commit -m "feat: portable fstab helper"
```

### Task 2: Golden rootfs builder

**Files:**
- Create: `scripts/wd-build-golden-rootfs`
- Modify: `scripts/wd-build-rootfs` to delegate to the new builder
- Test: `tests/test-wd-build-golden-rootfs.sh`
- Consumes from Task 1: `wd-fix-fstab`

**Interfaces:**
- Consumes: a verified base tarball and optional `.sha256`.
- Produces: `wd-build-golden-rootfs --source <tarball> --out <dir>`; emits
  `wd-golden-<stamp>.tar.xz`, `.sha256`, and a build report.

- [x] **Step 1: Write the failing test**

Create `tests/test-wd-build-golden-rootfs.sh`. It creates a tiny fake base
tarball containing `etc/debian_version`, `etc/fstab` with
`UUID=stale / ext4 defaults 0 1`, `etc/shadow` with a non-root hash, and
`lib/modules/6.12.117-wdnas/modules.dep`. After the builder runs, assert:
- output tarball and `.sha256` exist;
- extracted `etc/fstab` has no line whose second field is `/`;
- extracted `etc/shadow` root hash matches the hash for `wdnas2026`;
- extracted `/etc/wd/golden-version` contains the kernel string.

- [x] **Step 2: Run test to verify it fails**

Run: `sh tests/test-wd-build-golden-rootfs.sh`
Expected: FAIL because the builder does not exist.

- [x] **Step 3: Implement `scripts/wd-build-golden-rootfs`**

Extract the source into a private temp dir, call `wd-fix-fstab` on
`etc/fstab`, set root password with `chpasswd`, write
`etc/wd/golden-version`, remove SSH host keys, `/etc/machine-id`, WireGuard
private keys, and saved Wi-Fi credentials, then rearchive with
`tar --numeric-owner` and write `sha256sum` output to the sidecar. Refuse to
run if the source digest does not match its sidecar when present.

- [x] **Step 4: Run test to verify it passes**

Run: `sh tests/test-wd-build-golden-rootfs.sh`
Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add scripts/wd-build-golden-rootfs scripts/wd-build-rootfs tests/test-wd-build-golden-rootfs.sh
git commit -m "feat: deterministic golden rootfs builder"
```

### Task 3: Boot candidate validation and boot state

**Files:**
- Create: `rescue/wd-root-probe`
- Create: `rescue/wd-boot-status`
- Modify: `rescue/appliance-init`
- Modify: `rescue/diagnose.sh`
- Test: `tests/test-wd-root-probe.sh`

**Interfaces:**
- Consumes from Task 1: `wd-fix-fstab`.
- Produces: `wd-root-probe --root <dir> --kernel <version>`; prints one JSON
  line with `valid`, `reason`, `modules`, `fstab`. Exit 0 if valid, 1 if not.
- Produces: `boot.*` fields in `status.json` and
  `/wd-state/boot-state.json`.

- [x] **Step 1: Write the failing test**

Create `tests/test-wd-root-probe.sh` with:
- valid fixture: `/etc/debian_version`, executable `/sbin/init`,
  `/lib/modules/6.12.117-wdnas/modules.dep`, portable fstab → expect
  `valid=true`;
- invalid fixture A: no `/sbin/init` → `reason=missing-init`;
- invalid fixture B: modules for `5.10.0` only → `reason=wrong-modules`;
- duplicate-candidate simulation: two fixture dirs, one containing
  `/etc/wd/boot-priority=1`; assert the priority fixture sorts first.

- [x] **Step 2: Run test to verify it fails**

Run: `sh tests/test-wd-root-probe.sh`
Expected: FAIL because `rescue/wd-root-probe` does not exist.

- [x] **Step 3: Implement `rescue/wd-root-probe`**

Check markers in the exact order: `debian_version`, executable init,
`lib/modules/$kernel`, then fstab root identity. Call `wd-fix-fstab` only
after the marker checks pass. Print the required JSON line and exit status.

- [x] **Step 4: Modify `rescue/appliance-init`**

Replace the current marker check at lines 43-70 with: mount candidate ro;
call `wd-root-probe`; collect valid candidates; sort by `boot-priority` then
device name; mount winner rw; write `pending` to
`/newroot/wd-state/boot-state.json`; copy the same decision into
`/run/wd/boot-decision.json`; `pivot_root`; exec init. If no candidate is
valid, enter setup and write `boot.reason` into the backchannel.

- [x] **Step 5: Implement `rescue/wd-boot-status`**

Add a small service that, after `multi-user.target`, writes `ok` with UTC
timestamp to `/wd-state/boot-state.json`. If three consecutive boots are
`pending`, the appliance must enter setup with `boot.status=failed`.

- [x] **Step 6: Run tests**

Run: `sh tests/test-wd-root-probe.sh`
Expected: PASS.
Run: `sh -n rescue/appliance-init && sh -n rescue/wd-boot-status`
Expected: no output.

- [x] **Step 7: Commit**

```bash
git add rescue/wd-root-probe rescue/wd-boot-status rescue/appliance-init rescue/diagnose.sh tests/test-wd-root-probe.sh
git commit -m "feat: validate boot candidates and publish boot state"
```

### Task 4: Hypervisor stick preparation

**Files:**
- Create: `scripts/wd-prepare-stick`
- Test: `tests/test-wd-prepare-stick.sh`

**Interfaces:**
- Consumes from Task 1: `wd-fix-fstab`.
- Consumes from Task 2: golden tarball format.
- Produces: `wd-prepare-stick --device /dev/sdX --tarball <file|url> [--sha256 <file>] --confirm ERASE`.

- [x] **Step 1: Write the failing test**

Create `tests/test-wd-prepare-stick.sh`. It uses a temporary fake device path
and stubs `fdisk`, `mke2fs`, `mount`, and `tar` through a temporary PATH. Assert:
- missing `--confirm ERASE` exits 1 before any stub is called;
- `/dev/nvme0n1` is refused;
- a path ending in a digit is refused or treated as a partition without
  appending `p1`;
- a golden fixture extracts and the script calls `wd-fix-fstab`;
- low free space triggers exit 1.

- [x] **Step 2: Run test to verify it fails**

Run: `sh tests/test-wd-prepare-stick.sh`
Expected: FAIL because the script does not exist.

- [x] **Step 3: Implement `scripts/wd-prepare-stick`**

Parse exact flags. Refuse mounted devices via `/proc/mounts`, RAID members via
`/proc/mdstat`, and any device not matching `/dev/sd[a-z]`. Verify source
digest. Wipe 2 MiB, create one MBR partition, `mke2fs -F -t ext4 -L rootfs`,
mount, extract, call `wd-fix-fstab`, set root password to `wdnas2026`, check
free space >= 128 MiB, sync, unmount, print report. Allow only local paths or
the GitHub release URL.

- [x] **Step 4: Run test to verify it passes**

Run: `sh tests/test-wd-prepare-stick.sh`
Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add scripts/wd-prepare-stick tests/test-wd-prepare-stick.sh
git commit -m "feat: offline flash-drive preparation"
```

### Task 5: Web installer improvements

**Files:**
- Modify: `rescue/setup/cgi-bin/install`
- Modify: `rescue/setup/index.html`
- Test: `tests/test-installer.sh`

**Interfaces:**
- Consumes from Task 1: `wd-fix-fstab`.
- Consumes from Task 3: `boot.*` backchannel fields.
- Produces: `existing=1` mode, Basic auth, `src` allowlist, dry-run checkbox,
  `/install.state` polling data.

- [x] **Step 1: Write the failing test**

Create `tests/test-installer.sh` with CGI-style input cases:
- no auth → output contains `401` and no wipe command;
- `os=/dev/sda1` → plan uses `/dev/sda1`, not `/dev/sda1p1`;
- `src=https://evil.example/x` → refused;
- `existing=1` with a mounted ext4 fixture → no `dd`/`fdisk` in output;
- `dry=1` → output contains `DRY RUN`, write log unchanged.

- [x] **Step 2: Run test to verify it fails**

Run: `sh tests/test-installer.sh`
Expected: FAIL.

- [x] **Step 3: Modify `rescue/setup/cgi-bin/install`**

Add Basic auth check for `admin`/`WdNasControl2026` from the appliance shadow
file. Fix partition derivation: if `$OSDEV` already ends in a digit, use it as
the partition. Add `existing=1` branch that mounts the selected ext4
partition and unpacks into it without wiping. Restrict `src` to local
`/data/...` or `https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/...`.
Write progress lines to `/run/wd/install.state` and expose that path to the UI.

- [x] **Step 4: Modify `rescue/setup/index.html`**

Add auth prompt, dry-run checkbox, existing-partition option, and a polling
panel that displays `/install.state`.

- [x] **Step 5: Run tests**

Run: `sh tests/test-installer.sh`
Expected: PASS.
Run: `sh -n rescue/setup/cgi-bin/install`
Expected: no output.

- [x] **Step 6: Commit**

```bash
git add rescue/setup/cgi-bin/install rescue/setup/index.html tests/test-installer.sh
git commit -m "feat: safer web installer and existing-partition mode"
```

### Task 6: Password-only SSH recovery

**Files:**
- Modify: `rescue/appliance-init`
- Modify: `rescue/diagnose.sh`
- Modify: golden builder from Task 2
- Test: `tests/test-password-ssh.sh`

**Interfaces:**
- Consumes from Task 2: root hash for `wdnas2026`.
- Produces: Dropbear command without `-s`, `-g`, or `-w`; `ssh.auth=password`
  in status.

- [x] **Step 1: Write the failing test**

Create `tests/test-password-ssh.sh` that reads the literal Dropbear command
line in `rescue/appliance-init` and asserts it contains `-R -p 22` and does
not contain `-s`, `-g`, or `-w`. It also asserts `wd-build-golden-rootfs`
contains a `chpasswd` call and that `docs/INSTALL-START-HERE.md` contains
`wdnas2026`.

- [x] **Step 2: Run test to verify it fails**

Run: `sh tests/test-password-ssh.sh`
Expected: FAIL on the current `-R -s -p 22`.

- [x] **Step 3: Implement**

Change the appliance Dropbear line to `/usr/sbin/dropbear -R -p 22`. Ensure
appliance `/etc/shadow` root hash matches `wdnas2026`. Add
`ssh.auth=password` and `ssh.root_login=enabled` to `diagnose.sh`. Add the
first-login warning to the golden MOTD.

- [x] **Step 4: Run test to verify it passes**

Run: `sh tests/test-password-ssh.sh`
Expected: PASS.

- [x] **Step 5: Commit**

```bash
git add rescue/appliance-init rescue/diagnose.sh scripts/wd-build-golden-rootfs docs/INSTALL-START-HERE.md tests/test-password-ssh.sh
git commit -m "feat: password-only recovery SSH"
```

### Task 7: Storage manager

**Files:**
- Create: `web/api/storage`
- Create: `web/storage.html`
- Test: `tests/test-storage-api.sh`
- Consumes from Task 5: Basic auth convention.

**Interfaces:**
- Consumes: `/proc/partitions`, `/proc/mdstat`, `smartctl`, `findmnt`.
- Produces: `GET /api/storage` report JSON; `POST /api/storage` with
  `{action, device, confirm}` returning `{job_id, status}`.

- [x] **Step 1: Write the failing test**

Create `tests/test-storage-api.sh`. With fake `/proc` fixtures and stubbed
`smartctl`, assert:
- no auth → 401;
- `GET` report contains disks, RAID, and free-space keys;
- `POST` action `format-data` without exact confirmation → 400;
- `POST` with device `/dev/nvme0n1` → 400;
- allowed `format-data` returns a job id and writes a line to the backchannel.

- [x] **Step 2: Run test to verify it fails**

Run: `sh tests/test-storage-api.sh`
Expected: FAIL because the endpoint does not exist.

- [x] **Step 3: Implement `web/api/storage`**

Implement a busybox CGI in sh. Whitelist device names `/dev/sd[a-z]` and
`/dev/md[0-9]`. Actions: `format-data`, `create-raid1`, `smart-check`. Each
write action requires `confirm=ERASE` exactly, the documented admin password,
and writes a job record to `/run/wd/backchannel/storage-jobs.json`.

- [x] **Step 4: Implement `web/storage.html`**

Add a read-only overview table plus the three action forms with explicit
confirmation fields. Use the existing dashboard styling and no external JS.

- [x] **Step 5: Run tests**

Run: `sh tests/test-storage-api.sh`
Expected: PASS.

- [x] **Step 6: Commit**

```bash
git add web/api/storage web/storage.html tests/test-storage-api.sh
git commit -m "feat: storage manager page and API"
```

### Task 8: Documentation and two-pass verification

**Files:**
- Modify: `README.md`, `docs/INSTALL-START-HERE.md`, `docs/INSTALLER.md`,
  `docs/RESCUE.md`, `docs/USB-INSTALL-CHECKLIST.md`, `docs/RECOVERY.md`
- Create: `docs/START-PL.md`, `docs/VERIFICATION.md`
- Test: `tests/test-docs-contract.sh`

**Interfaces:**
- Consumes: all previous tasks.

- [x] **Step 1: Write the failing test**

Create `tests/test-docs-contract.sh` asserting:
- no primary install doc contains `PARTUUID=` as a required boot step;
- `README.md` contains `wdnas2026` and says first flash is seller-side;
- `docs/RESCUE.md` contains `boot.candidates`, `boot.selected`, and
  `boot.reason`;
- `docs/START-PL.md` exists and contains the unpack-onto-USB flow;
- `docs/VERIFICATION.md` has two completed pass sections with dates.

- [x] **Step 2: Run test to verify it fails**

Run: `sh tests/test-docs-contract.sh`
Expected: FAIL.

- [x] **Step 3: Rewrite docs**

Follow the newbie flow in the design. Keep serial/TFTP only in
`docs/RECOVERY.md`. Replace UUID pass criteria with marker/fstab/boot-status
criteria. Document one root password and one web admin password.

- [x] **Step 4: Run scripted Pass 1**

Use loop-backed files or temp dirs to verify three different UUIDs/labels,
password config, installer dry-run, storage API auth, and backchannel schema.
Write exact commands and outputs into `docs/VERIFICATION.md`.

- [x] **Step 5: Hardware Pass 2**

After the xHCI blocker is cleared, cold boot with two different prepared
sticks, no serial. Verify web UI, password SSH, storage manager, data disk
mount, and a deliberately invalid stick landing in setup with a readable
reason. Record results in `docs/VERIFICATION.md`.

- [x] **Step 6: Run documentation test**

Run: `sh tests/test-docs-contract.sh`
Expected: PASS.

- [x] **Step 7: Commit**

```bash
git add README.md docs/START-PL.md docs/VERIFICATION.md docs/INSTALL-START-HERE.md docs/INSTALLER.md docs/RESCUE.md docs/USB-INSTALL-CHECKLIST.md docs/RECOVERY.md tests/test-docs-contract.sh
git commit -m "docs: portable newbie flow and verification"
```

## Self-review

- Spec coverage: golden image (Tasks 1-2), boot validation/status (Task 3),
  hypervisor prep (Task 4), installer (Task 5), password SSH (Task 6),
  storage manager (Task 7), docs/verification (Task 8), research/decisions in
  the linked design. No uncovered spec section.
- Step scan: each task ends with an independently runnable test and commit.
- Type consistency: `wd-fix-fstab <path>`, `wd-root-probe --root --kernel`,
  `wd-prepare-stick --device --tarball --confirm`, and `/api/storage` names are
  used consistently across tasks.
- Review Focus: all five listed failure modes have a named test in Tasks 1, 2,
  3, and 8.
- Proportion: the plan stays at decision and test level; bodies are described,
  not transcribed.
