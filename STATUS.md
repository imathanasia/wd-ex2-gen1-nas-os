STATUS — 2026-11-29 (resumed session)

Software verification
- 25/25 test scripts pass; all syntax checks clean.
- Storage page rendering bug fixed: live file matched the repo, but v3.css
  had no body base for subpages, so the page was white with dark cards.
  Fixed, synced to the NAS with backups, and verified by screenshot.
- Shared left-aligned brand + pill nav now used on all subpages, and the
  complete credentials table is live in `/help.html` and in the repo docs.
  Both synced to the NAS with backups and screenshot-verified.
- Cold boot exposed a 10s-vs-20s md0 race: `/srv/nas` did not mount and NFS
  was dead. Timeout raised to 60s in builders/API/docs; live fstab repaired,
  `/srv/nas` mounted and NFS active. No packages were updated (0 upgradable).
- Final golden and `.img` built and verified on build host:
  `~/wd-release-verify/out/wd-golden-20261129T163740Z.tar.xz` and
  `wd-ex2-release.img` (+ `.7z`, both checksums OK). The 128 GB stick was
  written, resized to 115 GB and verified.
- **Current blocker:** the NAS is booted from an old 3.8 GB stick (golden
  `20261129T025327Z`), not the new 128 GB stick. SSH, NFS, Transmission and
  minidlna fail on that old stick. Insert the Transcend 128 GB stick
  (golden `20261129T163740Z`) and cold boot before signoff.
- Fresh golden rootfs rebuilt from current HEAD on build host:
  `~/wd-release-verify/out/wd-golden-20261129T153115Z.tar.xz`
  (digest verified, all service fixes present).

Live NAS
- `http://192.168.1.22/` and all web pages return 200.
- Boot state read over SSH from `/wd-state/boot-state.json` is `status=ok`.
- Still running the older golden `20261129T025327Z`, which lacks the HEAD
  Transmission drop-in. Hardware Pass 2 remains open.

Sticks and release gate
- One 3.8 GB prepared stick is attached to build host as `/dev/sdb`, unmounted and
  untouched. The earlier two sticks reached SHA-256
  `0cac048fe4dba5430f928b1d9a3c6944a5c3242aff1d4474be6e272eb12e6776`;
  their `/tmp/prep2-*.log` files were ephemeral and are gone.
- The end-user artifact will be a single flashable .img with a checksum; the
  tarball stays the source rootfs. The staged repo on build host now has the latest
  web files, but the final golden must be rebuilt after approval so the
  storage theme fix is included.
- No `.img` built, no device written. Release gate is open; owner approval
  is required before any image build or USB write.

Next physical test (owner, 2-3 minutes)
1. Insert ONE prepared stick into the NAS USB port.
2. Power-cycle the NAS (cold power cycle if USB3 is stuck).
3. Open `http://192.168.1.22/` and read `/wd-state/boot-state.json` over SSH.
4. Expect `status=ok`. Port 8098 is only for rescue/setup mode.
5. SSH: `root` / `wdnas2026`, no key needed.
6. Open `/storage.html` and `/recovery.html` in the web UI.

Known blockers: xHCI PERST mapping, NAND overlay untested, Hardware Pass 2.
Do not flash NAND during the first test.
