# Setup installer

The web installer is a fallback for preparing a stick on the NAS itself. The
normal path is `scripts/wd-prepare-stick` on a computer.

## Access

Open `http://<nas>/` while the device is in setup mode. Sign in with
`admin` / `WdNasControl2026`. This credential protects destructive endpoints.

## Modes

- **Dry run** — validates the target, source and plan without writing.
- **Fresh install** — wipes 2 MiB, writes one MBR ext4 partition labelled
  `rootfs`, unpacks the verified tarball and writes a portable `/etc/fstab`.
- **Existing partition** (`existing=1`) — unpacks into an already formatted
  ext4 partition without wiping it. Useful when the stick was prepared by
  hand.

Sources are limited to a local `/data/...` file or a URL under the project's
GitHub releases. A `.sha256` sidecar is **mandatory**; the installer refuses to
continue without it.

## Progress

The CGI writes `/run/wd/install.state`, also served at `/install.state`. The UI
polls it while the installer runs. BusyBox httpd buffers CGI output, so the
polling panel is the progress view.

## Validation

After unpacking, the installer calls `wd-fix-fstab`. It removes any identity
based root line and adds `nofail,x-systemd.device-timeout=10s` to data mounts.
It then reports the selected partition and the source digest.

The boot manager independently validates the result on the next boot and
publishes `boot.reason` in the backchannel.
