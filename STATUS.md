STATUS — 2026-11-29

Both 4 GB sticks finished successfully before the session interruption.
No new write was started.

Logs on build host:
- /tmp/prep2-sdb.log — ready: /dev/sdb1, sha256 0cac048fe4dba5430f928b1d9a3c6944a5c3242aff1d4474be6e272eb12e6776
- /tmp/prep2-sdc.log — ready: /dev/sdc1, same sha256

Both sticks were built from:
- golden image: wd-golden-20261129T025327Z.tar.xz
- root-owned files (verified 0/0 ownership in tar)
- fstab has no identity-based root line
- password: root / wdnas2026
- staged: nfs2root mitigation, storage CGI, recovery page, boot-state helper

The sticks are currently NOT attached to build host (lsblk shows no sdb/sdc).

Recovery image / installer:
- The NAND kernel/U-Boot were NOT changed.
- The recovery/setup web UI in the repo now links directly to the GitHub project,
  release page, and the flashable .img (tarball remains the build source).
- The NAND appliance image itself has NOT been flashed. It will be updated only
  after a RAM overlay boot test and explicit approval.

Next physical test (2-3 minutes when ready):
1. Insert ONE prepared stick into the NAS USB port.
2. Power-cycle the NAS (not just reboot, if USB3 is stuck).
3. Open http://192.168.1.22/ and read /wd-state/boot-state.json over SSH.
4. Check `status` and `selected`. Expected `status=ok`. Port 8098 is only for
   rescue/setup mode, not the normal USB root.
5. SSH: root / wdnas2026, no key needed.
6. Open /storage.html and /recovery.html in the web UI.

If no USB device appears, follow docs/HARDWARE-DIAGNOSTICS.md.
Do not flash NAND during this first test.
