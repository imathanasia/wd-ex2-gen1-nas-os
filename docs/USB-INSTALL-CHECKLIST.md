# USB install checklist

The preferred end-user artifact is the flashable .img. Use this checklist when
preparing a drive by hand from the source tarball instead.

## Target

- [ ] MBR partition table, one ext4 partition labelled `rootfs`.
- [ ] Golden tarball digest verified with `.sha256`.
- [ ] Tarball unpacked at the partition root, not inside a subdirectory.
- [ ] `/etc/debian_version` exists.
- [ ] `/sbin/init` or `/usr/sbin/init` is executable.
- [ ] `/lib/modules/6.12.117-wdnas` exists.
- [ ] `/etc/fstab` has no identity-based `/` line (UUID, partition UUID or label).
- [ ] Data mounts use `nofail,x-systemd.device-timeout=10s`.
- [ ] At least 128 MiB free after extraction.

## Boot check

- [ ] Power on without serial.
- [ ] `http://<nas>/` shows the dashboard.
- [ ] `:8098/status.json` reports `boot.selected` equal to the USB partition.
- [ ] `boot.reason` is `ok`; no `boot-failed-3x`.
- [ ] SSH `root` / `wdnas2026` works without a key.
- [ ] `/storage.html` opens with `admin` / `WdNasControl2026`.

## Negative check

- [ ] A stick with a different UUID but the same files boots.
- [ ] A stick with missing modules lands in setup with
      `boot.reason=wrong-modules`.
- [ ] Two sticks conflict resolved by `/etc/wd/boot-priority=1`.

UUIDs and labels remain visible for diagnostics only. They are not pass
criteria.
