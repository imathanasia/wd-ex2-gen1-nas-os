# Build host cleanup / preserved artifacts (2026-11-18)

Host: `build-host` (`build host`), access via `ssh -i ~/.ssh/build-host-key -p 22 -o IdentitiesOnly=yes build-host` (see `./BUILD-HOST-ACCESS.md`).

## WD NAND backup (preserved)

- Copied from build host `~/wd-nand-backup/` to this repo: `build host-backups/wd-nand-backup-2026-11-18.tar.gz`
- Size: 111M
- SHA256: `3f90814b552357e222432ffb950ae07952ec6e1d6feefcb0060fcd6b999cc39d`
- Verify: `sha256sum build host-backups/wd-nand-backup-2026-11-18.tar.gz`
- Original directory remains on build host at `~/wd-nand-backup/`.

## wd-build trimmed to rebuild inputs/docs

`~/wd-build` reduced from ~3.8G to ~388K. Removed extracted kernel trees/tarballs, built images/modules/appliance artifacts, and disposable logs/outputs (`linux-6.12.117*`, `linux-5.10.109*`, `uImage-*`, `zImage_*`, `modules-*`, `appliance.squashfs`, `output`, `dropbear-src`, `appliance-boot`, etc.).

Retained rebuild inputs/scripts/docs:
- `appliance-bootstrap-init`, `appliance-init`
- `bootlog_debian_tux.txt`
- `build-appliance-boot.sh`, `build-appliance-initramfs.sh`, `build-appliance.sh`
- `config-6.12.117`
- `initramfs-init`
- `install-cgi`
- `kernel.config-5.10.109-armada370`
- `rescue/build-initramfs.sh`, `rescue/build-rescue-kernel.sh`, `rescue/diagnose.sh`, `rescue/init`, `rescue/motd.sh`, `rescue/motd.txt`
- `setup-index.html`

Rebuild outputs/artifacts are not stored on build host after cleanup; regenerate from these inputs and project docs/scripts as needed.

## Other build host state (2026-11-18)

- `~/ac68u/`: scratch firmware `.trx` files removed (~267M); kept `femctrl6-readback.sh`.
- `/var/tmp`: removed stale `.guestfs-0` and `vzdumptmp83452_104`; remaining entries are system-managed.
- `~/iqnap/`: kept (active development, ~14G).
- `~/syno-pat/`: reduced to `tools/` and `mining/` (~2.3M). Removed `pats/`, `venv/`, and extracted `work/` (ds213j/ds218j trees; required `sudo -n` for root-owned files). PAT inputs/rebuilt outputs/venv can be regenerated from retained tools and project notes.
- Kept: `~/wd-gpl/`, `~/wd-mockups/`, `~/wd-nand-backup/`.

## Resume

- Before state-changing actions, re-verify host identity and `sudo -n` as in `BUILD-HOST-ACCESS.md`.
- For WD rescue/appliance/kernel rebuild work, use retained `wd-build` inputs plus this project's `rescue/`, `dts/`, `docs/`, and `scripts/`; do not assume removed build host build artifacts exist.
- NAND backup archive in this repo is the preserved local copy; original remains on build host.
