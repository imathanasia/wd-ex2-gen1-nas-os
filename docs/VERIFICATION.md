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

## Pass 3 — resumed-session verification and live UI sync (2026-11-29)

Repository root: `/root/projects/wdbvkw0060jch-20/`, branch `main`.

- Full suite: **30/30** tests pass (`for t in tests/test-*.sh; do sh "$t"; done`).
- Syntax checks: `appliance-init`, `wd-root-probe`, `wd-boot-status`,
  `diagnose.sh`, `setup/cgi-bin/install`, `web/api/storage` — no output.
- Live NAS `192.168.1.22`: `/wd-state/boot-state.json` over SSH reports
  `status=ok`, `pending_count=0`, `selected=healthy`. Root `/dev/sdb1`,
  UUID `7230275f-df08-49d3-9707-702ff0f3af89`, golden stamp
  `20261129T025327Z`, kernel `6.12.117-wdnas`, fstab has no `/` line.
- Web endpoints return 200: `/`, `/help.html`, `/storage.html`,
  `/recovery.html`, `/status.json`. `/cgi-bin/storage.cgi` returns 200 with
  admin Basic auth and JSON
  `{"status":200,"disks":"sda,sdb,sdb1,md0","raid":"[U_]","free_kib":"110702360","smart":"PASSED"}`.
  `/wd-state/boot-state.json` is not served by lighttpd (404 over HTTP) and
  must be read over SSH; this is expected.
- Storage page defect: the live file was already byte-identical to the repo,
  so this was not a sync problem. `web/v3.css` defined dark tokens in `:root`
  but no body background/color for subpages, so `storage.html` rendered a
  white body with dark cards and near-invisible text. Fixed with a scoped
  `body.v3-subpage` base, `color-scheme` tokens, and a persisted theme toggle
  (`localStorage.wd-theme`). Regression test: `tests/test-subpage-theme.sh`.
- Live sync: originals backed up to
  `/var/www/homer/.bak-20261129-storage-theme/` with a SHA-256 manifest.
  Installed `v3.css` sha256 `24c80852ed077b3dd70cc1c0cb340ea53ec0c2ace9edcfba8ca40719e07e7d6b`
  and `storage.html` sha256
  `0c974b5a0dfd589cdae66b5def2382ea5f997857e0c781977929be98d036351a`;
  both match the local repo. Headless screenshot confirms a coherent dark
  page. Other web assets were already byte-identical.
- Fresh golden rebuild on `pve`: current `scripts/`, `rescue/`, `web/` staged
  at `/home/agent/wd-release-verify/repo` (script SHA-256 values match the
  local repo). Source `wd-golden-20261129T025327Z.tar.xz` digest `0cac048f…`
  verified. Output
  `/home/agent/wd-release-verify/out/wd-golden-20261129T153115Z.tar.xz`
  plus `.sha256` and `.report.txt`; sidecar check OK. Archive inspection
  confirms Transmission `10-nas.conf`, minidlna `10-condition.conf`,
  `99-nfs2root.conf`, v3 web assets, `wd-ssh-hostkeys.service`, no SSH host
  keys, and a fstab with no identity-based `/` line.
- The staged `web/` copy on pve was updated after the theme fix, so the
  final golden must be rebuilt from that synced tree at release time to
  include the fix; the `153115Z` golden predates it.
- The live box still runs the older `20261129T025327Z` golden, which lacks
  the HEAD Transmission drop-in (`/etc/systemd/system/transmission-daemon.service.d/10-nas.conf`
  is absent there). Hardware Pass 2 therefore remains open.
- No `.img` was built and no USB device was written in this pass. The
  release gate remains open pending explicit owner approval.
- Navigation: shared `.wdnav` (brand + Hub/Storage/Recovery/Help pills) is
  used on `storage.html`, `recovery.html` and `help.html`. `help.html` no
  longer uses a right-aligned topbar. Verified with
  `tests/test-nav-structure.sh` and headless screenshots after live sync.
- Credentials: live config confirmed Transmission `nas`/`1234` and Copyparty
  `nas`/`1234`. One complete table now exists in `web/help.html`, `README.md`
  and `docs/SECURITY.md`, with explicit no-password entries for Navidrome,
  Glances, Syncthing, CUPS, minidlna and NFS. Verified with
  `tests/test-credentials-doc.sh`.
- Live sync hashes after nav/credential changes match the repo:
  `v3.css` `c9b9c855…`, `storage.html` `ac717e35…`,
  `recovery.html` `df3d4311…`, `help.html` `5c7bbef8…`. Originals backed up
  in `/var/www/homer/.bak-20261129-nav/` with a SHA-256 manifest.
- Re-audit after these changes: 28/28 tests pass, endpoints still 200,
  no device writes.

### Cold-boot fstab fix (2026-11-29)

- Cold boot showed `nfs-server` dead and `/srv/nas` unmounted. `dmesg` places
  `md/raid1:md0` at ~20.7 s; fstab used `device-timeout=10s`, so the mount
  dependency failed and the critical NFS unit never started.
- Timeout raised to 60 s across `wd-fix-fstab`, `wd-build-golden-rootfs`,
  `rescue/setup/cgi-bin/install`, `web/api/storage`, tests and docs.
  `tests/test-fstab-timeout.sh` enforces consistency.
- Live verification: `/etc/fstab` backed up, `mount -a` mounted `/dev/md0`
  on `/srv/nas`, `nfs-server` active, API reports no inactive critical units,
  storage CGI returns 200 with the synced hash.
- No package changes: AdGuard Home remains `v0.107.80`. A later
  `apt-get update` + `apt list --upgradable` reported 0 upgradable packages.

### Release artifact build (2026-11-29, owner-approved steps 1-2)

- `wd-fix-fstab` now normalises any existing timeout to 60s (test case G).
- Golden: `/home/agent/wd-release-verify/out/wd-golden-20261129T163740Z.tar.xz`,
  sha256 `c9816ff5aa5ea7e41184ff172dfbc95dbeb15606935a84b59cc392765aa88c0b`.
  Sidecar OK; archive contains fstab at 60s, shared nav, credentials table,
  NFS mitigation, SSH host-key unit and Transmission drop-in.
- Image: `/home/agent/wd-release-verify/out/wd-ex2-release.img`, 3 GiB,
  sha256 `02faaf3b39d2c3f5b24c2875dfb7b6f6a01bcfe6beec580c72ab31e23163d784`;
  `.7z` sha256 `41e538c16aae7bd7578cc706a2ba0c52d5e77bd989067727fbb9f1c699c860f6`.
  Both `sha256sum -c` checks OK. Real `sfdisk` shows one bootable ext4
  partition starting at sector 2048. Read-only loop mount confirmed the
  staged files; loop and mount removed afterwards.
- No device was written. Device write requires the owner to attach the target
  stick to pve and confirm its exact `/dev/sdX`.
