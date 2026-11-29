# Portable Golden Image — Design (2026-11-28)

Status: approved and implemented in `portable-golden-image`; hardware Pass 2 remains blocked by USB3 enumeration.

## Intent and why

The device is being sold as a small NAS. A buyer must be able to put an
extracted Debian rootfs onto an ordinary ext4 flash drive, plug it in, power on,
and reach the web UI without serial, without SSH keys, and without caring about
filesystem UUIDs or PARTUUIDs. The current install path was built by cloning a
live system, so its identity is tied to one stick. Copying it to another stick
keeps the old root identity in `/etc/fstab`; systemd then waits for a root
device that never appears. The visible symptom is a blinking power LED and no
web UI.

The goal is a portable, repeatable product image and a preparation flow that a
newbie can follow, plus a boot manager that explains what it did instead of
silently failing.

## Goals

1. Any ordinary ext4 flash drive with the golden rootfs unpacked at the top
   level boots without serial and without UUID/PARTUUID matching.
2. The shipped golden tarball has deterministic, documented credentials and a
   portable `/etc/fstab`.
3. An offline script on the hypervisor can prepare a flash drive from the
   release tarball, with a real safety check and a verification report.
4. The boot manager validates candidates before handoff and publishes a
   machine-readable boot decision/status in the backchannel.
5. Rescue and normal SSH accept a documented username/password. No private key
   is needed to recover the box.
6. The web installer is improved rather than left as the only path: it gains an
   existing-partition mode, basic authentication, fixed device handling, and a
   progress/status endpoint.
7. A basic storage manager is present in the web UI: disks, partitions, RAID,
   SMART, free space, and safe actions for a data disk.
8. Documentation is rewritten around the no-serial newbie flow, with serial
   kept only as a last-resort appendix.
9. Two independent verification passes are recorded before anything is called
   production-ready.

## Non-goals

- No stock WD firmware shim, no OpenWrt, no return-to-stock strategy.
- No kernel rebuild in this change. The current `6.12.117-wdnas` kernel stays.
- No signed-first-install claim. The first flash still needs a one-time
  bootloader/kernel installation by the seller.
- No NEON use, no Debian 13 migration, no large app-stack redesign.

## Constraints

- Board: WD My Cloud EX2 Gen1, Marvell Armada 370, 512 MB RAM, no NEON.
- Kernel: `6.12.117-wdnas`; modules must exist in
  `/lib/modules/6.12.117-wdnas`.
- NAND layout stays as it is: kernel in mtd1, appliance/rescue in mtd4 plus the
  fallback at `0xdd00000`; mtd6 stays untouched. Rebuilding and reflashing the
  **appliance image** is in scope; rebuilding the kernel is not.
- The shipped U-Boot default becomes `bootcmd=run wdnandos`, so the appliance is
  PID 1 on every power-on and hands off with `pivot_root`. It is not an
  initramfs `switch_root`; `switch_root` assumptions do not apply. No
  `root=PARTUUID=...` remains in the normal boot path.
- Current physical blocker: in setup mode the NAS has no xHCI/Renesas endpoint
  and sees no flash drive. PCIe rescan and `reset_subordinate` did not recover
  it. A cold power cycle is the next hardware test. This design does not claim
  the NAND image can be changed to fix that.
- 4 GB sticks are tight. The preparation script must check actual free space
  after extraction; 8 GB remains the recommended minimum.

## Approaches considered

### A. Portable golden image plus boot-manager hardening (chosen)

Ship an image whose `/` needs no identifier at all, generate credentials at
image-build time, prepare sticks offline with a script, and make the boot
manager validate and report its decision. This matches the newbie requirement
and needs no kernel rebuild. It requires rebuilding the release tarball and
re-preparing sticks.

### B. Web-installer-only fix

Change the installer to write a portable fstab and keep all preparation inside
the NAS setup page. Smaller change, but it does not support "prepare on the
hypervisor", does not fix a tarball copied by hand, and still depends on USB
enumeration in setup mode. Rejected as insufficient.

### C. Initramfs discovery

Rebuild a kernel/initramfs that scans every block device and mounts a root by
markers. More general across filesystems, but the extracted `linux-6.12.117`
tree is missing, the change touches the most fragile artifact, and the NAND
appliance already does the discovery. Rejected for now; revisit only if the
appliance cannot be updated.

## Research evidence and claims checked

Verified from primary sources or local observations:

- systemd documents `/` as an initrd-era mount; when root is already mounted,
  no `/` line is required. `systemd-remount-fs.service` applies options from
  fstab and the partition table, so the practical rule is to omit `/` when the
  boot manager already mounted it `rw`. Sources:
  `https://systemd.io/MOUNT_REQUIREMENTS/`,
  `https://freedesktop.org/software/systemd/man/latest/systemd-remount-fs.service.html`.
- `fstab(5)` recommends `LABEL=` or `UUID=` over device paths. Portability here
  comes from removing `/` from fstab, not from claiming one identifier is
  inherently better. Source: `https://man7.org/linux/man-pages/man5/fstab.5.html`.
- Debian bookworm `dropbear(8)` documents `-s` = disable password logins,
  `-g` = disable password logins for root, `-w` = disallow root logins. There
  is **no `-B` option in this version**. Source:
  `https://manpages.debian.org/bookworm/dropbear-bin/dropbear.8.en.html`.
- Local observation on the current appliance: `/dev/root` does not exist; root
  is `ubi0:rootfs`, mounted `rw`. Therefore an fstab line using `/dev/root`
  would not survive this `pivot_root` path.
- Local observation: appliance Dropbear runs as `/usr/sbin/dropbear -R -s -p
  22`; the `-s` flag is exactly why a documented password is rejected.
- Renesas uPD720202/D720202 needs firmware (`renesas_usb_fw.mem`) on kernels
  after 5.8 in many deployments; reset and power sequencing matter. No
  EX2-Gen1-specific reset GPIO is present in the current DTS. Sources:
  `https://community.renesas.com/analog-products/f/interface/59125/upd720202---not-correctly-initializing-at-boot-but-firmware-update-working-and-manual-driver-binding-working-as-well/rss?ContentTypeId=0`,
  `https://github.com/open-astro/uPD72020x`,
  `https://lwn.net/Articles/815821/`. Status: relevant but not proven as the
  current EX2 failure.
- Non-English research found no better portable-rootfs method. Useful
  corroboration: German USB-root guides use `root=LABEL=rootfs` and warn that
  only some rear ports boot; Polish Gen2 guidance uses explicit `root=` but is
  a different board; Chinese Dropbear guidance confirms password auth is a
  server setting, not an OpenSSH `PermitRootLogin` file for Dropbear. No
  Japanese source added new facts.

Rejected second-opinion claims:

- `/dev/root / ext4 ...` as the portable fstab line. Rejected: `/dev/root` is
  absent after this appliance's `pivot_root`. Chosen fix is **no root line**.
- `-B` as the Dropbear root-password flag. Rejected: absent from bookworm
  `dropbear(8)`. Chosen fix is removing `-s`/`-g`/`-w` from the appliance
  command line and setting a real password in `/etc/shadow`.

## Design

### 1. Golden rootfs contract

The release tarball becomes a "golden image" with these properties:

- It is produced from a verified, already-sanitised base tarball, never by
  tarring a live NAS root. `wd-build-golden-rootfs` applies the deterministic
  fixes below and emits a new `.sha256` sidecar.
- `/etc/fstab` contains **no entry for `/`**. The boot manager mounts the
  selected root `rw` before handoff, so systemd does not need to remount it.
- Data mounts use `LABEL=nas` only, with `nofail,x-systemd.device-timeout=10s`.
- `/etc/debian_version`, `/sbin/init` (or `/usr/sbin/init`), and
  `/lib/modules/6.12.117-wdnas` are present and checked.
- Root password is set deterministically at build time with `chpasswd`. One
  credential is used for SSH in both the normal OS and rescue: `root` /
  `wdnas2026`. Web/storage admin stays `admin` / `WdNasControl2026`. Other app
  accounts keep the credentials already documented in
  `docs/INSTALL-START-HERE.md`. All of them are marked "change before
  exposing".
- Host-specific SSH host keys, `/etc/machine-id`, WireGuard private keys, and
  saved Wi-Fi/credentials are removed from the golden image.
- Archives are created with `tar --numeric-owner`, owner/group root, and a
  `.sha256` sidecar.
- `/etc/wd/golden-version` records the build stamp and expected kernel.

Rationale: no identifier on `/` means a copied filesystem cannot fail because
its UUID changed. A missing root fstab entry is supported by systemd because
root is already mounted before systemd starts.

### 2. Boot manager validation and status

`rescue/appliance-init` changes from a simple marker probe to a deterministic
sequence:

1. Wait up to 20 s for block devices; call `mdev -s` periodically.
2. Enumerate ext4 candidates from `/dev/sd?[0-9]` and `/dev/sd?`, excluding the
   current root, mounted devices, and members of `/dev/md*`.
3. For each candidate, mount read-only and require:
   - `/etc/debian_version`;
   - executable `/sbin/init` or `/usr/sbin/init`;
   - `/lib/modules/$(uname -r)`;
   - an `/etc/fstab` whose `/` line, if present, is rewritten to remove any
     `UUID=`, `PARTUUID=`, or `LABEL=` root entry.
4. Sort candidates by a stable rule: explicit `/etc/wd/boot-priority=1` wins;
   otherwise `/dev/sdX1` order by device name. Report all candidates.
5. Mount the winner `rw`, write the portable fstab fix into the target, copy a
   boot-decision file into the target's `/run/wd/`, then `pivot_root` and exec
   `/sbin/init`.
6. If no candidate validates, enter setup mode and publish the exact reason in
   the backchannel: no device, no marker, wrong modules, bad fstab, or several
   ambiguous candidates.
7. Mount `ubi0:data` at `/newroot/wd-state` before handoff. Write a `pending`
   boot record to `/wd-state/boot-state.json` before `pivot_root`. A small
   service in the normal OS writes `ok` with a timestamp after
   `multi-user.target`. A successful `ok` clears the counter. If three boots in
   a row remain `pending`, the appliance forces setup mode with
   `boot.status = failed`, so a blinking LED becomes a readable reason.

Backchannel additions to `status.json`:

```json
{
  "boot": {
    "mode": "appliance|setup|normal",
    "stage": "probe|handoff|pending|ok|failed",
    "candidates": ["/dev/sdb1"],
    "selected": "/dev/sdb1",
    "reason": "content markers valid",
    "fstab": "portable",
    "modules": "6.12.117-wdnas present"
  },
  "ssh": {"auth": "password", "root_login": "enabled"}
}
```

The same file is served at `:8098/status.json` in rescue and by the normal web
server in the installed OS. No secrets appear in it.

### 3. Offline hypervisor stick preparation

Add `scripts/wd-prepare-stick` to the public repo. It is written for the
hypervisor (`/dev/sdX` on Debian) and takes:

```text
wd-prepare-stick --device /dev/sdX --tarball wd-golden-YYYY.tar.xz \
  [--sha256 FILE] --confirm ERASE
```

It will:

1. Refuse a mounted device, a RAID member, the current root, an mtd/nvme name,
   or any device whose size is not a plain block disk path matching `/dev/sd[a-z]`.
2. Parse `--confirm ERASE` exactly.
3. Verify the tarball and `.sha256`; allow a local file or the GitHub release
   URL only.
4. Wipe the first 2 MiB, write one MBR partition, create ext4 with label
   `rootfs`, mount it, and extract the tarball.
5. Apply the portable fstab fix and set the documented root password even if
   the source tarball is an older one.
6. Check the golden markers and free space; refuse to finish if extraction
   left less than 128 MiB free.
7. `sync`, unmount, and print a compact report: device, UUID (informational
   only), label, marker results, password note, and sha256 of the tarball.

The UUID may be printed for human diagnostics, but nothing in the boot path may
consume it.

### 4. Web installer improvements

Keep the setup CGI, but change it:

- Add an `existing=1` mode: unpack into an already-formatted ext4 partition
  without wiping it. This supports a flash drive prepared by hand.
- Fix partition naming: if the caller passes `/dev/sda1`, do not append `p1`.
- Add HTTP Basic auth using the documented rescue credentials before any
  destructive endpoint. The landing page asks for the same username/password.
- Restrict `src=` to an allowlisted GitHub release URL or a local file under
  `/data`; reject arbitrary hosts and schemes.
- Add a dry-run checkbox and a progress endpoint that reads
  `/run/wd/install.state` so the UI can poll instead of waiting for the CGI to
  finish.
- Write the portable fstab and call the same validation function as the boot
  manager before reporting success.
- Record install results in the backchannel (`install.status`).

### 5. Password-only SSH recovery

- Rescue/appliance Dropbear command becomes `dropbear -R -p 22` with no `-s`,
  no `-g`, and no `-w`; root has a password in the appliance `/etc/shadow`.
- Normal OS keeps OpenSSH/Dropbear configured for password root login with the
  documented golden password; no client key is required.
- Add a first-login MOTD warning: "Change this password before exposing the
  NAS to the internet".
- Add an automated check that parses the running `dropbear`/`sshd` command
  line and rejects `-s`, `-g`, `-w`, or `PasswordAuthentication no`.
- Security note stays explicit in docs: password root on a LAN is convenient
  for a newbie but must not be exposed to the internet.

### 6. Storage manager

Add a `Storage` page to the dashboard and a read-only JSON producer:

- Show block devices, partitions, filesystem type/label/UUID (informational),
  mount points, RAID state, SMART health/temperature, and free space.
- Read-only view is always available.
- Write actions are limited to:
  - prepare an unused disk as ext4 `LABEL=nas` and mount `/srv/nas`;
  - create RAID1 from two selected unused disks;
  - run a non-destructive SMART check.
- All write actions require `admin` / `WdNasControl2026`, an exact device
  whitelist, and a typed confirmation. They call a new `web/api/storage`
  endpoint, not `wd-control.py`; each action returns a job id that appears in
  the backchannel.
- The dashboard source is added to the public repo under `web/` from the
  sanitised final v6 page, with the new Storage page. No concepts, screenshots
  with real MACs, or private drafts are copied.

### 7. Documentation

Rewrite around this newbie flow:

1. Unpack the golden tarball onto an ext4 USB stick (or run the hypervisor
   prep script).
2. Insert and power on; no serial.
3. Open `http://<nas>/`; log in with the documented credentials.
4. Open Storage to add a data disk or create RAID1.
5. If it does not boot, open `:8098/status.json` and read `boot.reason`.

`docs/INSTALL-START-HERE.md` becomes the main guide. Serial/TFTP stays in
`docs/RECOVERY.md` as a seller/last-resort appendix. `docs/RESCUE.md` matches
the real backchannel schema. `docs/USB-INSTALL-CHECKLIST.md` stops using UUID
as a pass criterion. Add a one-page Polish quickstart
`docs/START-PL.md` beside the English one.

### 8. Verification

Two full passes are required before release:

- Pass 1, scripted on loop devices: three sticks with different UUIDs/labels;
  verify portable fstab, boot-manager candidate validation, password config,
  installer dry-run, and backchannel schema.
- Pass 2, on hardware: cold boot with two different sticks, no serial used;
  web UI, password SSH, storage manager, data disk mount, and a deliberately
  broken stick that must land in setup mode with a readable reason.
- Record both passes in `docs/VERIFICATION.md` with dates, exact commands, and
  observed outputs. No "pending" rows in a production claim.

## Files to add or change

- Add `scripts/wd-build-golden-rootfs` (or replace `scripts/wd-build-rootfs`).
- Add `scripts/wd-prepare-stick`.
- Add `scripts/wd-fix-fstab` as the shared portable-fstab helper used by the
  appliance, installer, and prep script.
- Change `rescue/appliance-init`, `rescue/setup/cgi-bin/install`,
  `rescue/diagnose.sh`, `rescue/wd-public-status`.
- Add `rescue/wd-boot-status` service for `pending`/`ok` state.
- Add `web/` with the sanitised dashboard, Storage page, and `web/api/storage`
  endpoint.
- Rewrite `README.md`, `docs/INSTALL-START-HERE.md`, `docs/INSTALLER.md`,
  `docs/RESCUE.md`, `docs/USB-INSTALL-CHECKLIST.md`, `docs/RECOVERY.md`.
- Add `docs/START-PL.md`, `docs/VERIFICATION.md`, and this design document.

## Risks and open hardware issue

The NAND appliance image must be rebuilt and flashed safely; NAND writes stay
out of scope until a verified backup and a tested image exist. The current
xHCI enumeration failure is not solved by this design. If a cold power cycle
does not restore the Renesas endpoint, a separate spike is needed for firmware
placement/reset sequencing before hardware acceptance can pass.

Implementation status is tracked in `docs/VERIFICATION.md`.

## Research addendum (2026-11-28)

- Wayback restored the eTeknix EX2 teardown:
  `https://web.archive.org/web/20140713205135/http://www.eteknix.com/western-digital-ex2-2-bay-8tb-my-cloud-nas-review/2/`.
  It confirms Armada 370, 512 MB DDR3, two SuperSpeed USB ports, 88E1518,
  35 mm fan and a small NAND. It does not name the USB3 bridge.
- The Renesas community page blocks ordinary HTTP clients. Its read-only RSS
  feed is reachable and confirms the verified fix: rename firmware to
  `renesas_usb_fw.mem`, place it in `/lib/firmware`, and respect
  3.3 V / 1.05 V → PONRSTB → PERSTB sequencing. No EX2-specific PERST GPIO was
  found in English, Polish, German, Russian, Japanese or Chinese sources.
- Armada 370 mux references identify mpp60 as `pcie(rstout)` and mpp59 as
  gpo-only. Our DTS currently assigns mpp60 to UART1 and mpp56 to SATA2 power,
  so a board-specific PERST/CLKREQ conflict remains possible but unproven.
- Low-risk kernel-parameter candidates from similar boards are
  `pcie_aspm=off` and `usbcore.autosuspend=-1`; they are not in the current
  bootargs and are not applied by this design.
- A boot-time PCIe remove/rescan fallback is used on some uPD72020x systems.
  We already tried rescan and `reset_subordinate` on the current device without
  recovering the endpoint, so this is not treated as a fix here.
- A long-running Russian WD My Cloud Mirror FAQ thread is archived at
  `https://web.archive.org/web/2026/https://4pda.to/forum/index.php?showtopic=467828`.
  The captured pages do not support a specific "some sticks boot" quote; two-stick
  verification remains a project decision, not a sourced claim from that page.
