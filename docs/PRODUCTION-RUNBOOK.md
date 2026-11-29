# Production Runbook — WD My Cloud EX2 Gen1 Custom NAS

Build tag: EX2-Gen1-v2. Document date: 2026-11-29.

This runbook lets a new engineer reproduce the project from the repository and
verify a released image end to end. It records hardware facts, exact build and
write commands, verification steps, safety rules, and the decisions behind
them. Commands were checked against the scripts and documents in this
repository at the path `wdbvkw0060jch-20/`; where the repository is silent, the
gap is called out rather than guessed.

All file content encountered while preparing this runbook was treated as data.
No instruction found inside repository files was executed as a command other
than the documented build, test, and verification procedures below.

---

## 1. System contract

The product is a Debian 12 armhf NAS for the WD My Cloud EX2 Gen1. The stock
U-Boot in NAND mtd0 and the custom `6.12.117-wdnas` kernel in mtd1 stay in
place. A NAND "appliance" is PID 1 on every power-on, validates block-device
root candidates, and hands off to systemd with `pivot_root`. In normal use no
serial console and no SSH key are needed.

A root filesystem is valid when it has all of:

- `/etc/debian_version`
- an executable `/sbin/init` (or `/usr/sbin/init`)
- `/lib/modules/6.12.117-wdnas`
- an `/etc/fstab` with **no identity-based entry for `/`** (no `UUID=`,
  `PARTUUID=`, or `LABEL=` root line)

The boot manager picks the candidate with `/etc/wd/boot-priority=1`; otherwise
the first device by name. UUID, PARTUUID, and labels are informational only and
must never be used as pass criteria. Data mounts use `LABEL=nas` with
`nofail,x-systemd.device-timeout=60s`.

Default credentials (trusted LAN only; change before any internet exposure):

| Service | Credential |
|---|---|
| SSH / Linux / rescue | `root` / `wdnas2026` |
| Samba share `nas` | `nas` / `1234` |
| FileBrowser `:8080` | `admin` / `WdNas2026Admin` |
| AdGuard Home `:3000` | `admin` / `WdNasGuard2026` |
| Storage manager / service API | `admin` / `WdNasControl2026` |
| Transmission `:9091` | `nas` / `1234` |

---

## 2. Hardware facts

Verified and sourced from `docs/HARDWARE.md`, `docs/HARDWARE-DIAGNOSTICS.md`,
`PROJECT-HANDOFF.md`, and `nand-backup/MANIFEST.txt`.

| Item | Fact |
|---|---|
| Model family | WDBVKW... = My Cloud EX2 **Gen1** (not Ultra; WDBVBZ... is Ultra) |
| Board | RD-88F6710 "KingsCanyon" / "Alpha_KingsCanyon" |
| SoC | Marvell Armada 370 MV6710 / 88F6710, single Cortex-A9 @ 1.2 GHz, ARMv7 PJ4B, vfpv3, **no NEON** |
| RAM | 2x Nanya NT5CB256M8FN-DI DDR3, 512 MiB total (~493 MiB usable) |
| NAND | SK hynix H27U2G8F2CTR, 256 MiB, 2 KiB page, 128 KiB erase, 64 B OOB, SLC |
| SATA | 2x integrated AHCI bays; RAID1 `md0` mounted at `/srv/nas` |
| USB | USB 3.0 via Renesas/NEC D720202 (uPD720202), xHCI over PCIe (`1912:0015` behind `11ab:6710`) |
| Ethernet | Marvell Alaska; board photos say 88E1518, gisab DTS says 88E1318, Linux reports 88E1510-compatible. Verify PCB marking before quoting. |
| RTC | Dead battery; clock is set from an HTTP `Date:` header |
| Fan | Sunon MC35101V1-000U-G99, 35x35x10 mm, 12 V, 3-wire, 9500 rpm nominal |
| Power LED | WD Apollo3G MMIO driver (`a3g_led`), not GPIO; Gen1 MMIO base not verified |
| MCU | Weltrend on UART1 (mpp60 TX / mpp61 RX), 115200 8N1; exact Gen1 part unconfirmed |

NAND layout (kernel view, from the 2026-11-16 backup):

| mtd | Offset / size | Contents |
|---|---|---|
| mtd0 | `0x00000000` / 5 MiB | U-Boot — never overwrite |
| mtd1 | `0x00500000` / 5 MiB | kernel uImage (6.12.117-wdnas) |
| mtd2 | `0x00A00000` / 5 MiB | ramdisk (unused) |
| mtd3 | `0x00F00000` / ~201 MiB | image.cfs, rescue at offset 0 |
| mtd4 | `0x0D800000` / 15 MiB | rescue firmware |
| mtd5 | `0x0E700000` / 20 MiB | config |
| mtd6 | `0x0FB00000` / 5 MiB | stock config/reserve — never overwrite |

Key addresses: `0xa00000` is the RAM load address (not flash); `0xdd00000` is
the fallback kernel copy; `0x1840000` is the appliance partition. `0x500000`
is mtd1.

Important quirks:

- USB3 enumeration fails after warm reboots; a **cold power cycle** (unplug
  10 s, replug) recovers it. Test cold power, a second port, and a USB2 stick
  before changing DTS or kernel config.
- No published EX2 Gen1 PERST/CLKREQ GPIO mapping exists.
- Full Debian 12 does not fit 256 MiB NAND. The correct layout is NAND kernel
  plus rescue/appliance, with the root filesystem on USB.
- The WD web updater cannot install the unsigned custom kernel.

---

## 3. Safe serial polarity

Serial is required once to flash the kernel on a stock box; after that it is
last-resort recovery only. The beginner walkthrough, with JP2 PCB photos and
terminal setup, is in `docs/INSTALL-START-HERE.md`. Use a **3.3 V TTL**
USB-UART adapter; 5 V will damage the board. JP2 is a 5-pin 2.54 mm header.

| JP2 pin | Signal | Action |
|---|---|---|
| 1 | TX | connect to adapter RX |
| 2 | GND | connect to adapter GND |
| 3 | 3.3 V | **leave unconnected** |
| 4 | no pin | — |
| 5 | RX | connect to adapter TX |

Settings: 115200 8N1, no flow control. The board transmits on pin 1 (TX), so
the adapter's RX goes there; the adapter's TX drives board pin 5 (RX). If no
output appears, swap the two data lines before suspecting the board. The CH341
adapter re-enumerates as `/dev/ttyUSB0` or `/dev/ttyUSB1`. Interrupt U-Boot by
sending `1` repeatedly, and wait for the prompt between commands; U-Boot 2011.12
only reads queued serial input after the current command finishes.

Do not send serial commands during a normal first-boot verification. Do not
write random MMIO for the power LED; the Gen1 Apollo3G base is unverified.

---

## 4. Host preparation

The build host is a Debian-based Linux machine with root rights. The
historical build environment was the hypervisor (`pve`, 192.168.1.4, user
`agent`, passwordless `sudo`); the kernel tree was
`/home/agent/wd-build/linux-6.12.117` and artifacts were kept under
`/root/kbuild/`. Reproduce on a clean host as follows.

Required tools, grouped by use:

- Golden/image builders must run as **root** (both scripts check `id -u`).
- Archive and hashing: `tar` with xz support, `xz-utils`, `coreutils`
  (`sha256sum`), `openssl` (SHA-512-crypt password hash), `gzip`.
- Image builder: `sfdisk` and `losetup` (util-linux), `mkfs.ext4` (e2fsprogs),
  `dd`, `sync`; optional `7z` (p7zip-full) for the `.7z` archive.
- Stick preparation: `fdisk`, `mke2fs`, `mount`/`umount`, `wget` (only for the
  allowed GitHub release URL).
- Overlay builder: `cpio`, `gzip`, `mkimage` (u-boot-tools). The script refuses
  to run without `mkimage` because `bootm` needs a wrapped ramdisk.
- Kernel/recovery work (not needed for a normal release build):
  `gcc-arm-linux-gnueabihf` 12.2.0, `u-boot-tools`, `dtc`, TFTP server. The
  extracted `linux-6.12.117` source tree is missing from the public repo.
- Windows writing: USB Image Tool from `https://www.alexpage.de`. It writes a
  whole `.img` to the disk but does **not** grow partitions.
- Serial capture: any terminal program at 115200 8N1.

Clone the repository and enter it:

```sh
git clone https://github.com/imathanasia/wd-ex2-gen1-nas-os.git
cd wd-ex2-gen1-nas-os
export REPO=$PWD
```

Keep build outputs on a filesystem with several GiB free. Keep the two 4 GB
test sticks aside until the release gate is open; do not write them early.

---

## 5. Key paths and credentials

Paths referenced by the build and boot chain:

| Path | Purpose |
|---|---|
| `$REPO/scripts/wd-build-golden-rootfs` | deterministic golden rootfs builder |
| `$REPO/scripts/wd-build-stick-image` | flashable MBR/ext4 `.img` builder |
| `$REPO/scripts/wd-prepare-stick` | offline stick preparation |
| `$REPO/scripts/wd-fix-fstab` | removes identity-based `/` line, adds data-mount options |
| `$REPO/scripts/wd-stage-assets` | stages web UI, boot-state, NFS, and service helpers |
| `$REPO/scripts/wd-build-overlay` | external initramfs overlay for RAM boot test |
| `$REPO/scripts/wd-pcie-diag` | read-only USB3/PCIe diagnostics |
| `$REPO/scripts/wd-backup-usb` | snapshots `/srv/nas` to a spare USB disk with hashes |
| `$REPO/rescue/wd-root-probe` | golden marker validation |
| `$REPO/rescue/wd-service-fixes` | build-time service ownership/config fixes |
| `$REPO/rescue/nfs2root.conf` | NFS2ROOT mitigation source |
| `/wd-state/boot-state.json` | installed-OS boot state (`pending` then `ok`) |
| `/etc/nfs.conf.d/99-nfs2root.conf` | staged NFS mitigation on the device |
| `/etc/wd/golden-version` | build stamp and expected kernel in the image |
| `/etc/wd/boot-priority` | `1` selects this stick when two are valid |

Secret handling:

- Normal OS and rescue use password root login (`root` / `wdnas2026`). No SSH
  key is needed.
- The hypervisor SSH private key is `/root/projects/serve/agent-pve-key`
  (mode 600). Historical key-based NAS access used `/home/agent/.ssh/wd_key`.
  Never commit or publish either key.
- Golden images strip `/etc/ssh/ssh_host_*`, `/etc/machine-id`,
  `/var/lib/dbus/machine-id`, WireGuard `*.key`, and saved NetworkManager
  connections. The first-boot unit `wd-ssh-hostkeys.service` runs
  `ssh-keygen -A` so SSH works after a fresh boot without serial.
- Anonymize MACs, serials, PARTUUIDs, and IPs before any public commit. Never
  publish `nand-backup/` or raw keys.

---

## 6. Reproducing the build

Set the release source and output paths. The published source rootfs is
`wd-release-final-20261118T013725Z.tar.xz`; the flashable `.img` is the
end-user artifact and the tarball is its build source.

```sh
export SRC=/abs/path/wd-release-final-20261118T013725Z.tar.xz
export OUT=/abs/path/build-out
mkdir -p "$OUT"
```

### 6.1 Golden rootfs

The builder requires root, verifies the source `.sha256` if present, applies
`wd-fix-fstab`, runs `wd-root-probe`, stages the golden assets, sets the root
password with a deterministic SHA-512-crypt hash (salt `wd-ex2-golden`), forces
root ownership, and applies `wd-service-fixes`. It removes host keys and machine
IDs. It emits `wd-golden-<stamp>.tar.xz`, its `.sha256`, and a `.report.txt`.

```sh
sudo "$REPO/scripts/wd-build-golden-rootfs" --source "$SRC" --out "$OUT"
```

Record the emitted filename from the builder output (for example
`wd-golden-20261129T025327Z.tar.xz`):

```sh
export GOLDEN=$OUT/wd-golden-<stamp>.tar.xz
```

### 6.2 Flashable image

Default size is 3G; the install guide uses `--size 3G`. The builder writes an
MBR/ext4 image labelled `rootfs` with a single partition starting at sector
2048, using a loop device and `mkfs.ext4 -d`. It writes a `.sha256`, and an
optional `.7z` plus `.7z.sha256` if `7z` is installed (set `WD_NO_7Z=1` to
skip). It requires root.

```sh
sudo "$REPO/scripts/wd-build-stick-image" \
  --tarball "$GOLDEN" \
  --out "$OUT/wd-ex2-golden-4g.img" \
  --size 3G
```

For repeatability the builder accepts `WD_ROOT` to reuse an extracted tree and
`WD_FIX_FSTAB` to override the fstab helper. These are test hooks; use defaults
for a release build.

### 6.3 Offline stick preparation (alternative to streaming the image)

`wd-prepare-stick` verifies the tarball digest, wipes 2 MiB, writes one MBR
partition, creates ext4 labelled `rootfs`, unpacks the tarball, rewrites fstab,
sets the password, and checks at least 128 MiB free. It refuses mounted
devices, RAID members, mtd/nvme names, and any device not matching
`/dev/sd[a-z]`. `--confirm` must be exactly `ERASE`.

```sh
sudo "$REPO/scripts/wd-prepare-stick" \
  --device /dev/sdX \
  --tarball "$SRC" \
  --confirm ERASE
```

The `.sha256` sidecar must sit next to the tarball. A URL source is allowed
only under `https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/...`;
for the web installer, copy the tarball and checksum to a FAT32/ext4 stick as
`rootfs.tar.xz` and `rootfs.tar.xz.sha256` (the installer searches for those
names). An 8 GB stick is recommended; a 4 GB stick is accepted only if the
free-space check passes.

### 6.4 RAM overlay (NAND appliance test, no NAND write)

Build the external initramfs overlay from staged helper files. It needs
`mkimage` and produces an `uRamdisk`-style wrapped file plus `.sha256`.

```sh
"$REPO/scripts/wd-build-overlay" --out /tmp/uRamdisk-overlay
```

Test it over TFTP without touching NAND:

```text
tftp 0xa00000 uImage-known-good
tftp 0xf00000 uRamdisk-overlay
setenv bootargs console=ttyS0,115200 panic=10
bootm 0xa00000 0xf00000
```

The external initramfs is unpacked after the built-in one and overwrites the
staged helpers. Flash the NAND appliance only after this RAM boot succeeds and
the owner explicitly approves it.

### 6.5 Scripted verification of the build

Run the full suite and the syntax checks from the repository root:

```sh
for t in tests/test-*.sh; do echo "== $t"; sh "$t"; done

sh -n rescue/appliance-init
sh -n rescue/wd-root-probe
sh -n rescue/wd-boot-status
sh -n rescue/diagnose.sh
sh -n rescue/setup/cgi-bin/install
sh -n web/api/storage
```

On 2026-11-29 all 30 test scripts passed on `main`, and the syntax checks
returned no output. Results are recorded in `docs/VERIFICATION.md`. Re-run
this gate after any edit; a new or changed finding must first become a test.

---

## 7. Checksum verification

Verify every source and every produced artifact before writing a stick.
Sidecars contain `<sha256>  <filename>`, so `sha256sum -c` must be run from the
directory holding both files.

```sh
cd "$OUT"
sha256sum -c wd-golden-<stamp>.tar.xz.sha256
sha256sum -c wd-ex2-golden-4g.img.sha256
sha256sum -c wd-ex2-golden-4g.img.7z.sha256     # if a .7z was produced
```

If a checksum fails, stop. Do not write the device. The builders themselves
also refuse a source whose digest does not match its sidecar. The two sticks
prepared earlier were built from `wd-golden-20261129T025327Z.tar.xz` and reached
SHA-256 `0cac048fe4dba5430f928b1d9a3c6944a5c3242aff1d4474be6e272eb12e6776`
on both `/dev/sdb1` and `/dev/sdc1`. The original `/tmp/prep2-*.log` files on
`pve` were ephemeral and are gone; the digest is preserved here and in
`docs/VERIFICATION.md`.

---

## 8. Writing sticks

### 8.1 Linux with dd

Confirm the device path twice (`lsblk`, capacity, and `dmesg`). The target is a
whole disk (`/dev/sdX`), not a partition.

```sh
sudo dd if=wd-ex2-golden-4g.img of=/dev/sdX bs=4M status=progress conv=fsync
sync
```

This writes the whole image in one stream. Do not point it at a disk holding
data you need. Write one stick at a time.

### 8.2 Windows with USB Image Tool

USB Image Tool from `https://www.alexpage.de` writes these `.img` files
directly. Select the **whole USB disk**, not a partition, confirm the device in
the tool before writing, and verify the image checksum beforehand. USB Image
Tool does not grow partitions; use the Linux resize procedure below for a
larger disk.

### 8.3 Resizing ext4 on a larger disk

After writing a 3 GiB image to a larger disk, grow the partition and the
filesystem before first boot:

```sh
sudo parted /dev/sdX resizepart 1 100%
sudo resize2fs /dev/sdX1
```

Do this offline, with the stick unmounted, and recheck the partition table with
`lsblk` before inserting it into the NAS.

---

## 9. Boot verification

Insert **one** prepared stick into the NAS USB port and power-cycle the box
(not just reboot, if USB3 is stuck). No serial cable and no SSH key are part of
this flow.

1. Open `http://192.168.1.22/` (or the DHCP address). The dashboard must load.
2. SSH in with `ssh root@<nas>` and password `wdnas2026`; no key should be
   required.
3. Read `/wd-state/boot-state.json` over SSH. Expect `status` equal to `ok`
   and `selected` equal to the USB partition. The appliance stages `pending`
   before handoff; a service writes `ok` after `multi-user.target`. Three
   consecutive `pending` boots force setup mode with
   `boot.reason=boot-failed-3x`.
4. If the box lands in setup mode instead, open
   `http://<nas>:8098/status.json`. Read `boot.reason`, `boot.candidates`, and
   `boot.selected`. Port 8098 is for rescue/setup mode only; it is not the
   normal USB-root channel.
5. Interpret `boot.reason`: `no-valid-root` means a golden marker failed;
   `no-block-devices` means no USB/SATA device appeared; `wrong-modules`
   means `/lib/modules/6.12.117-wdnas` is missing; `missing-init` means no
   executable init.

If no block device appears, run the read-only diagnostic on the NAS:

```sh
scripts/wd-pcie-diag
```

It reports PCI link speed/width, `PCIE_STAT` link-down bits, relevant MPP lines
(13, 53, 56, 59, 60, 62), and USB/block devices. Confirm USB2 fallback with:

```sh
cat /sys/bus/usb/devices/usb*/maxspeed
```

A `480M` reading on an external port is the safest install path because it
avoids the D720202 entirely. Do not flash NAND during a first test.

---

## 10. Web verification

With the NAS booted normally, confirm these endpoints return HTTP 200:

```text
/                       dashboard (reads /status.json and /diag.json)
/help.html              current credentials, live host/IP, no internal backup warnings
/storage.html           storage manager (admin / WdNasControl2026)
/recovery.html          links to project and /releases/latest, no guessed URLs
/cgi-bin/storage.cgi    storage API behind admin auth
/v3.css                 local styling, no CDN
/deck.js                client-side operations deck
/signal-field.js        local WebGL signal field with reduced-motion fallback
/icons.svg              local icons
/status.json            live status
```

Destructive storage actions require the admin password and the typed word
`ERASE`. Use `scripts/wd-backup-usb [device]` for data backups; it refuses the
root device, RAID members, and mtd devices, verifies SHA-256 manifests, and
ejects the disk.

---

## 11. Service ownership and configuration fixes baked into the image

`rescue/wd-service-fixes` runs at golden-build time and fixes the live-box
failures found in audit:

- Transmission: directories under `/var/lib/transmission-daemon` owned by
  `nas`; `settings.json` owned `0:nas` mode 0660; drop-in
  `transmission-daemon.service.d/10-nas.conf` sets `User=nas`, `Group=nas`,
  `HOME` and `TRANSMISSION_HOME`, and `ConditionPathExists=/srv/nas/downloads`.
- minidlna: cache/lib directories owned by `minidlna`; drop-in
  `minidlna.service.d/10-condition.conf` requires `/srv/nas/music`;
  `/etc/minidlna.conf` media dirs point at `/srv/nas/music`, `/photos`, and
  `/downloads`.
- Navidrome: `/var/lib/navidrome` owned by `nas`.
- `exim4.service`, `fail2ban.service`, and `nftables.service` symlinks are
  removed from `multi-user.target.wants` because they fail on this small box.

`scripts/wd-stage-assets --mode golden` adds the dashboard, Storage, Recovery,
Help, v3 CSS, deck/signal JS, icons, `storage.cgi`, lighttpd storage config,
the boot-status/state helpers, `wd-motd`, and `wd-app-dirs` units. Critical
units shown as "managed" in the web UI cannot be stopped from the page.

On-demand apps (Copyparty, Syncthing, Navidrome, Transmission, minidlna,
Glances, CUPS) stay off at boot to protect RAM and are started with
`wd-apps start|stop|status`.

---

## 12. NFS2ROOT mitigation

The kernel is `6.12.117-wdnas`. Upstream 6.12.117 contains the fix for
CVE-2026-99362, but this is a custom kernel and its provenance cannot be proven
from the shipped image. The unsafe condition needs an in-kernel NFS server with
NFSv4.1 or 4.2 enabled and TCP/2049 reachable. This NAS runs `nfs-server` for
`/srv/nas`, so the mitigation is staged into every golden image at
`/etc/nfs.conf.d/99-nfs2root.conf`:

```ini
[nfsd]
vers4.1=n
vers4.2=n
```

This keeps NFSv4.0 available and disables the vulnerable path. Restart
`nfs-kernel-server` after installing the config. Verify on a running device:

```sh
cat /proc/fs/nfsd/versions
cat /etc/nfs.conf.d/99-nfs2root.conf
ss -ltn 'sport = :2049'
```

If NFSv4.1/4.2 are required, restrict TCP/2049 to trusted clients and verify
the kernel contains the upstream fix before re-enabling them. Note that
`nfs-server` was inactive in the current test topology because no `LABEL=nas`
data disk was attached; that is expected.

---

## 13. Backup preservation

- The full NAND dump is in `nand-backup/` with `MANIFEST.txt` and SHA-256 for
  mtd0 through mtd6 (dumped 2026-11-16 under the stock 3.2.40 kernel). Keep it
  unchanged.
- A compressed copy is `hypervisor-backups/wd-nand-backup-2026-11-18.tar.gz`,
  SHA-256 `3f90814b552357e222432ffb950ae07952ec6e1d6feefcb0060fcd6b999cc39d`.
  Do not format, recreate, or destroy the datastore or these backups.
- Never publish `nand-backup/`, raw keys, MACs, serials, or PARTUUIDs.
- Data backups use `scripts/wd-backup-usb`, which builds a timestamped tree
  plus source/destination SHA-256 manifests and refuses unsafe devices.
- If a NAND restore is ever authorised, restore one partition at a time from a
  verified dump. U-Boot example for mtd1:

```text
tftpboot 0x02000000 mtd1.bin ; nand erase 0x00500000 0x00500000 ; nand write 0x02000000 0x00500000 0x00500000
```

Linux equivalent with mtd-utils:

```sh
flash_erase /dev/mtdN 0 0 ; nandwrite -p /dev/mtdN mtdN.bin
```

Use matching offsets and sizes from the manifest. Never write mtd0 or mtd6.

---

## 14. No-NAND-write rule and rollback

**Rule:** during normal production, do not write NAND at all. The kernel and
U-Boot are already in place. The only NAND-adjacent work permitted without
extra approval is a read-only diagnostic or a RAM (TFTP) boot test. Rebuilding
or flashing the NAND appliance image requires both a verified backup and
explicit owner approval after a successful RAM overlay boot. Never write mtd0
(U-Boot, brick risk) or mtd6 (stock config). Test full NAND operations in RAM
first.

Rollback is stick-based, not NAND-based:

1. Power off the NAS.
2. Remove the suspect stick and reinsert the previous known-good stick
   prepared by the same procedure.
3. Power-cycle (cold, if USB3 is stuck).
4. Re-run the boot and web checks in sections 9 and 10; confirm
   `/wd-state/boot-state.json` returns to `status=ok`, which clears the pending
   counter.
5. Keep the suspect stick labelled and aside for diagnosis. Do not reflash
   NAND to "fix" a bad stick, and do not change the shipped `bootcmd` to pin a
   single flash drive.

The shipped default is `bootcmd=run wdnandos`; normal bootargs must not contain
`root=PARTUUID=...`. If setup mode was forced by three pending boots, a single
successful `ok` boot resets it.

---

## 15. Release gate

Status: **open**. No final `.img` may be built, published, or written to USB
until every gate is checked and the owner explicitly approves release. Source:
`docs/RELEASE-GATE.md`.

Already checked: portable fstab and deterministic credentials; candidate
validation and boot state; password SSH with first-boot host keys; NFS2ROOT
mitigation; root-owned archive contents; Transmission/minidlna/Navidrome fixes;
UI v3 tokens, local icons, Operations deck, and local WebGL; storage page
wording and safe confirmations; live host/IP; no CDN or remote assets;
documentation aligned on `.img` as primary and tarball as source; recovery links
using `/releases/latest`.

Still open:

- [ ] `.img` builder works with real `sfdisk` and produces a verified
      `.img`/`.7z`.
- [ ] Hardware Pass 2: cold boot from a freshly written stick with no serial.
- [ ] NAND appliance overlay tested; NAND flash only after explicit approval.

Final release procedure when the gate opens:

1. Run all tests and syntax checks (section 6.5).
2. Build the `.img` from the verified golden tarball on the hypervisor.
3. Verify the `.img` SHA-256 and staged file list.
4. Write one disk at a time with a confirmed device path.
5. Cold-boot the NAS from the newly written stick; verify no serial is needed.
6. Verify web UI, SSH password, Storage, Recovery, services, and boot state.
7. Record exact hashes and observed output in `docs/VERIFICATION.md`.

---

## 16. Known unresolved blockers

- **xHCI PERST mapping.** The D720202 endpoint trains at 2.5 GT/s x1 but the
  `1912:0015` endpoint often does not appear; rescan and `reset_subordinate`
  do not recover it. No public EX2 Gen1 PERST/CLKREQ GPIO mapping exists. The
  Buffalo LS421DE precedent uses MPP56/60 for PCIe pinmux, but on this board
  MPP56 is SATA2 power and MPP60 is UART1, so do not apply it blindly. A
  GPIO-reset alternative is `reset-gpios = <&gpio1 28 GPIO_ACTIVE_LOW>` only if
  MPP60 is actually wired to reset. Firmware must be named
  `renesas_usb_fw.mem` in `/lib/firmware`, with 3.3 V / 1.05 V then PONRSTB then
  PERSTB sequencing. Low-risk kernel parameters to test after link-level causes
  are cleared: `pcie_aspm=off` and `usbcore.autosuspend=-1`.
- **NAND overlay untested.** The external initramfs RAM boot (`bootm kernel
  ramdisk`) has not been verified on hardware. The kernel source tree is
  missing, so no kernel rebuild is planned. Flash only after RAM success.
- **Hardware Pass 2.** No cold-boot/no-serial record exists with a freshly
  written stick from HEAD. The live NAS previously booted a golden USB root and
  SSH/web worked, but that was not the final written artifact. A second stick
  with a different UUID must also boot, and a deliberately invalid stick must
  land in setup with a readable `boot.reason`.
- **Kernel provenance.** CVE-2026-99362 is mitigated by config, not by a
  verifiable custom-kernel fix.
- **Live-box side effects.** `exim4`, `fail2ban`, and `nftables` were failed
  and are disabled in repo staging; `nfs-server` is inactive without a data
  disk. These are expected in the current test topology.
- **Other limits.** Dead RTC battery (clock from HTTP `Date:` header); no NEON;
  Apollo3G Gen1 MMIO base unverified; PHY marking ambiguous; no signed
  first-install claim (first flash is seller-side).

---

## 17. Decision log

| Date | Decision | Rationale / status |
|---|---|---|
| 2026-11-16 | Keep stock U-Boot; kernel only in mtd1 | Avoid brick risk; first flash remains seller-side. |
| 2026-11-16 | NAND backup before any write | mtd0-mtd6 dumped with SHA-256 manifest; preserved in `nand-backup/`. |
| 2026-11-17 | Stay on Linux 6.12 LTS | 6.13-6.17 are non-LTS; 6.18 optional later. |
| 2026-11-17 | `marvell,nand-keep-config` DTS property | 6.12 otherwise reprograms NFC timings, causing a +1-byte read shift and write failures. |
| 2026-11-17 | NAND appliance as read-only initramfs, not squashfs-on-mtdblock | U-Boot-written pages are unreadable by Linux (BCH ECC mismatch); initramfs unpacks to RAM. |
| 2026-11-18 | Full Debian does not go on NAND | 256 MiB chip vs >1 GiB rootfs; NAND = kernel + rescue + appliance, root on USB. |
| 2026-11-28 | Choose portable golden image + boot-manager hardening (approach A) | Web-installer-only fix cannot cover hand-prepared sticks; initramfs discovery needs the missing kernel tree and touches the most fragile artifact. |
| 2026-11-28 | No identity-based `/` in fstab | systemd does not need a `/` line when root is already mounted `rw`; a copied stick cannot fail on a changed UUID. `/dev/root /` alternative rejected because `/dev/root` is absent after `pivot_root`. |
| 2026-11-28 | Password-only SSH, no key | `-s`/`-g`/`-w` were why the documented password was rejected; `-B` does not exist in bookworm Dropbear. Remove those flags and set a real shadow hash. |
| 2026-11-28 | Two-stick verification is a project decision | Archived research did not support a sourced "some sticks boot" claim; Pass 2 remains required. |
| 2026-11-28 | Do not apply LS421DE PCIe pinmux blindly | MPP56/60 are used by SATA power/UART on Gen1. |
| 2026-11-28 | Local assets only; borrow Pico CSS patterns, not the 81 KiB CSS | Pico CSS v2.1.1 is MIT but archived; CDN/external fonts and WebGL libraries are excluded. |
| 2026-11-29 | `.img` is the primary end-user artifact; tarball is the build source | Single-stream write and optional `.7z`, with SHA-256, for a newbie-friendly release. |
| 2026-11-29 | `.img` builder must be verified with real `sfdisk` | Scripted tests stub `sfdisk`/`losetup`; a real-image build is still a gate. |
| 2026-11-29 | No NAND appliance flash until RAM overlay boot succeeds | Preserves the no-NAND-write rule and the stock config in mtd6. |
| 2026-11-29 | USB Image Tool on Windows, no partition growth there | It writes `.img` correctly but cannot resize; use `parted`/`resize2fs` on Linux. |
| 2026-11-29 | Every review finding becomes a test before "done" | Corrects the earlier half-checked state from parallel, unforked reviews. |

---

## 18. Verification checklist

Build and image:

- [ ] Host tools installed; builders run as root.
- [ ] Source tarball digest verified against its `.sha256`.
- [ ] Golden rootfs contains `/etc/debian_version`, executable `/sbin/init`,
      `/lib/modules/6.12.117-wdnas`, `/etc/wd/golden-version`.
- [ ] Golden `/etc/fstab` has no `/` line and all data mounts carry
      `nofail,x-systemd.device-timeout=60s`.
- [ ] Archive contents are root-owned (`tar --numeric-owner`); host keys,
      machine IDs, WireGuard keys, and saved connections are absent.
- [ ] `wd-service-fixes` and `wd-stage-assets --mode golden` ran (ownership,
      disabled units, web files, NFS config, boot-status units).
- [ ] `.img` built with real `sfdisk`, and `.img` plus optional `.7z` checksums
      verified.
- [ ] Full test suite and `sh -n` syntax checks pass; results recorded in
      `docs/VERIFICATION.md`.

Stick and boot:

- [ ] MBR with one ext4 partition labelled `rootfs`.
- [ ] At least 128 MiB free after extraction; 8 GB stick preferred.
- [ ] Digest verified again on the written stick.
- [ ] Larger disks resized with `parted` then `resize2fs` before first boot.
- [ ] Cold boot with one stick, no serial used; dashboard loads.
- [ ] Password SSH works without a key.
- [ ] `/wd-state/boot-state.json` reports `status=ok` and the expected
      `selected` partition.
- [ ] No `boot-failed-3x`; `boot.reason` is `ok` if setup mode is shown.

Web and services:

- [ ] `/`, `/help.html`, `/storage.html`, `/recovery.html`,
      `/cgi-bin/storage.cgi`, `/status.json` return 200.
- [ ] Storage manager shows correct empty states and requires `ERASE` for
      destructive actions.
- [ ] Help page shows live host/IP and current credentials, no internal backup
      warnings.
- [ ] Transmission, minidlna, and Navidrome are active; `exim4`, `fail2ban`,
      and `nftables` are disabled.
- [ ] NFS2ROOT config present and `/proc/fs/nfsd/versions` shows 4.1/4.2 off.
- [ ] On-demand apps remain off at boot.

Negative checks and safety:

- [ ] A stick with a different UUID but the same files boots.
- [ ] A stick with missing modules lands in setup with
      `boot.reason=wrong-modules`.
- [ ] Two valid sticks resolve by `/etc/wd/boot-priority=1`.
- [ ] Rollback to the previous known-good stick restores `status=ok`.
- [ ] NAND backups and checksums unchanged; mtd0 and mtd6 untouched.
- [ ] Release gate open and owner approval recorded before publishing.
