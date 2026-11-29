# Rebuild state — final handoff (2026-11-29)

The owner closed this project for now. Nothing is to be powered, replugged or
written without a new explicit request. This file is the handoff record for a
future session that picks the work up again.

## Repository state

- `origin/main` at `845685d` (`docs: restore one-time serial first-install guide`).
- 30/30 test scripts passed at signoff; `sh -n` checks clean; worktree clean
  apart from local-only artifacts described below.
- README has the v2 banner and a four-image live gallery.
- `docs/INSTALL-START-HERE.md` contains the one-time serial first-install path
  with JP2 PCB photos; `docs/IMAGE-CREDITS.md` records the Apache-2.0 crop.
- `docs/RELEASE-GATE.md`, `docs/VERIFICATION.md`, `docs/PRODUCTION-RUNBOOK.md`
  and `AUDIT.md` hold the evidence and decision log.

## Local artifacts kept in this folder

| Path | Purpose |
|---|---|
| `build/wd-golden-20261129T163740Z.tar.xz` | Final golden rootfs, exact release source. |
| `build/wd-golden-20261129T163740Z.tar.xz.sha256` | Digest sidecar (verified after copy). |
| `build/wd-golden-20261129T163740Z.tar.xz.report.txt` | Builder report. |
| `build/config-6.12.117` | Kernel config used for the 6.12 build. |
| `logs/wd-ex2-release.img.sha256` | Flashable image digest, kept after image deletion. |
| `logs/wd-ex2-release.img.7z.sha256` | Compressed image digest, kept after deletion. |
| `logs/wd-golden-20261129T153115Z.tar.xz.*` | Superseded golden report/digest, historical. |
| `logs/serial-diagnostic-20261129.txt` | Serial capture showing the wrong-stick boot. |

Digests:

```text
c9816ff5aa5ea7e41184ff172dfbc95dbeb15606935a84b59cc392765aa88c0b  wd-golden-20261129T163740Z.tar.xz
02faaf3b39d2c3f5b24c2875dfb7b6f6a01bcfe6beec580c72ab31e23163d784  wd-ex2-release.img
41e538c16aae7bd7578cc706a2ba0c52d5e77bd989067727fbb9f1c699c860f6  wd-ex2-release.img.7z
```

## Rebuilding the flashable image

The build host must be Linux with root rights and `sfdisk`, `losetup`,
`mkfs.ext4`, `7z` and `openssl`. The container `local host` has no free loop device;
the build host `build host` was used for the release build.

```sh
# From this project folder, on a host with loop devices:
sudo scripts/wd-build-stick-image \
  --tarball build/wd-golden-20261129T163740Z.tar.xz \
  --out wd-ex2-release.img --size 3G
sha256sum -c logs/wd-ex2-release.img.sha256
```

The result is a 3 GiB MBR image with one bootable ext4 partition labelled
`rootfs` at sector 2048. Write the whole disk (`/dev/sdX`), never a partition,
then grow a larger disk with `parted resizepart 1 100%` and `resize2fs`.
To rebuild the golden itself, use `scripts/wd-build-golden-rootfs` with the
public source tarball `wd-release-final-20261118T013725Z.tar.xz` from the
GitHub release; the stored golden above is the exact artifact that produced
the release image.

## What was intentionally deleted

- On `build host`: the generated `wd-ex2-release.img`, `wd-ex2-release.img.7z`,
  superseded golden tarballs, the temporary `wd-release-verify/` staging copy
  of `scripts/`, `rescue/` and `web/`, the LAN preview/server files, old golden
  build trees, and `/tmp/wd*` scratch files. Their digests and rebuild commands
  are preserved above; none contained unique source.
- On `local host`: WD-related files under `/tmp/opencode/` (screenshots, preview
  renders, CDP helper, console captures). The final screenshots, banner and
  README were already committed to this repository.
- Verification before deletion: the staged scripts matched the repo, the
  golden digest was checked after copy, and no loop mounts or HTTP preview
  servers were left running.

## Open items, closed by owner decision

- The 128 GB Transcend stick was written and resized successfully but never
  cold-boot-signoff. The NAS was last seen booted from an old 3.8 GB stick.
- Deck/mobile screenshots were not added; the gallery can gain two rows later.
- NAND overlay RAM test was not performed; no NAND flash is planned.
- Final physical power-down was left to the owner.

Do not treat these as test failures. They are deliberate, owner-approved stops.
