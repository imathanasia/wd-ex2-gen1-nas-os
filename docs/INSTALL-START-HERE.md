# Start here — WD My Cloud EX2 Gen1

This guide is for a box that already has this project's NAND kernel and boot
manager. If it does not, see `docs/RECOVERY.md`; the first flash is seller-side.

## 1. Prepare a flash drive

### Fast path — stream a disk image

The end-user artifact is the flashable .img; the tarball is only the source
rootfs used to build it or feed the web installer. Build once on a Linux
computer with root rights:

```sh
scripts/wd-build-stick-image \
  --tarball /absolute/path/wd-golden-<stamp>.tar.xz \
  --out wd-ex2-golden-4g.img --size 3G
```

This writes a 3 GiB MBR/ext4 image labelled `rootfs`, containing the golden
rootfs with root-owned files, a portable `/etc/fstab`, the documented password
and the first-boot services. The `.img` and its optional `.7z` archive are
digest-verified. Write the whole disk in one stream:

```sh
sudo dd if=wd-ex2-golden-4g.img of=/dev/sdX bs=4M status=progress conv=fsync
sync
```

On Windows, USB Image Tool from https://www.alexpage.de can write these `.img`
files directly. Select the whole USB disk, not a partition, and confirm the
device before writing.

Do not point this at a disk containing data you need. To use a larger disk,
grow the partition and filesystem after writing:

```sh
sudo parted /dev/sdX resizepart 1 100%
sudo resize2fs /dev/sdX1
```

### Option A — offline script on a Linux computer

Download from [the v1.0.0 release](https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/tag/v1.0.0) the asset and checksum. Use [releases/latest](https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/latest) if a newer image is published:

```sh
wget https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/download/v1.0.0/wd-release-final-20261118T013725Z.tar.xz
wget https://github.com/imathanasia/wd-ex2-gen1-nas-os/releases/download/v1.0.0/wd-release-final-20261118T013725Z.tar.xz.sha256
```

For the **web installer**, copy both files to a FAT32/ext4 stick and rename
them to `rootfs.tar.xz` and `rootfs.tar.xz.sha256`. The installer searches for
those names. For the offline script, keep the release names and use the paths
shown below.

Then prepare the stick:

```sh
scripts/wd-prepare-stick --device /dev/sdX \
  --tarball /absolute/path/wd-release-final-20261118T013725Z.tar.xz \
  --confirm ERASE
```

Keep the `.sha256` sidecar next to the tarball; it is required. The script
refuses mounted devices, RAID members, NVMe names and wrong arguments.
 It wipes 2 MiB, creates one MBR ext4 partition labelled `rootfs`,
unpacks the golden image, rewrites `/etc/fstab`, sets the documented root
password and verifies free space. The filesystem UUID is printed only for
diagnostics; nothing in the boot path depends on it.

### Option B — unpack by hand

1. Format the stick as MBR with one ext4 partition labelled `rootfs`.
2. Extract the golden tarball to the partition root:
   `tar -xf wd-golden-<stamp>.tar.xz -C /mnt/stick`.
3. Ensure `/etc/debian_version`, `/sbin/init` and
   `/lib/modules/6.12.117-wdnas` exist.
4. Remove any identity-based `/` line from `/etc/fstab` (filesystem UUID,
   partition UUID or label). The boot manager also repairs old images.
5. Unmount the stick and insert it into the NAS.

An 8 GB stick is recommended. A 4 GB stick works only if the script's free
space check passes.

## 2. Boot

Power on. The NAND appliance waits for block devices, validates candidates and
boots the chosen one. Open `http://<nas>/` in a browser.

If nothing appears, open `http://<nas>:8098/status.json`. Read `boot.reason`,
`boot.candidates` and `boot.selected`. These say whether a stick was found,
rejected or selected.

## 3. First login

| Service | Address | User | Password |
|---|---|---|---|
| Dashboard | `http://<nas>/` | — | — |
| SSH | port 22 | `root` | `wdnas2026` |
| FileBrowser | `:8080` | `admin` | `WdNas2026Admin` |
| AdGuard Home | `:3000` | `admin` | `WdNasGuard2026` |
| Storage manager | `/storage.html` | `admin` | `WdNasControl2026` |
| Transmission | `:9091` (on demand) | `nas` | `1234` |
| Copyparty | `:3923` (on demand) | `nas` | `1234` |

Navidrome, Glances, Syncthing, CUPS, minidlna and NFS have no shipped web
password; set or restrict their logins before exposing the NAS. The full,
always-current table is on the device at `/help.html`, and the same list is in
`README.md` and `docs/SECURITY.md` in the repository.

Change these before exposing the NAS to the internet. The login MOTD repeats
this warning.

## 4. Add data storage

Open `/storage.html`. It lists disks, RAID state, SMART and free space. Use
"Format a data disk" for an unused disk (ext4 `LABEL=nas`), "Create RAID1" for
two unused disks, or "SMART check" for a read-only health check. Destructive
actions require the admin password and the typed word `ERASE`.

## 5. Replacing the stick

Power off, replace the stick with another one prepared the same way, power on.
No identifier change is needed. If two valid sticks are inserted, the one
with `/etc/wd/boot-priority=1` wins; otherwise the first by device name wins.

## Troubleshooting

- `boot.reason: no-valid-root` — no stick passed marker validation. Re-check
  `/etc/debian_version`, `/sbin/init` and modules.
- `boot.reason: no-block-devices` — no USB/SATA device appeared. Try a cold
  power cycle and another port; see `docs/RECOVERY.md`.
- SSH password rejected — the image was copied from an old live system. Use a
  golden image or `scripts/wd-prepare-stick`, which sets the password.
- Serial/TFTP is a last resort only and is documented in `docs/RECOVERY.md`.
