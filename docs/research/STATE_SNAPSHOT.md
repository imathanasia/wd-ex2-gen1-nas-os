# STATE_SNAPSHOT — WD My Cloud EX2 Gen1 (generated 2026-12-15)

Run this first each session (research-index method).
Hashes below were taken locally at repo HEAD `02a5ea31` (the research-index
commit follows this snapshot; scripts/tests unchanged since).

## Repo identity

| Item | Value |
|---|---|
| Repo | `imathanasia/wd-ex2-gen1-nas-os` |
| HEAD at snapshot | `02a5ea3102f61b66ffca642efc3f4b637cd2f4e4` (`docs: record final rebuild state and cleanup`) |
| v1.0.0 tag commit | `df6af2507b975b7103445ef1194daa7c5bf16cdf` (`EX2-Gen1-v1 initial public release`, 2026-11-18) |
| Commits v1.0.0..HEAD | 43 (UI v3, storage API, portable installer, 60 s fstab fix, serial guide, banner/gallery) |
| Worktree | clean apart from untracked `gpl-src/` (local GPL mirror, gitignored content) |
| Tests | 30 scripts in `tests/`; last full pass 30/30 at 2026-11-29 signoff |

## Artifact hashes (the release identity)

| Path | Size | SHA-256 |
|---|---|---|
| `build/wd-golden-20261129T163740Z.tar.xz` | 370,252,984 | `c9816ff5aa5ea7e41184ff172dfbc95dbeb15606935a84b59cc392765aa88c0b` |
| `build/config-6.12.117` | 143,497 | `8f14366f001922637f082d9aa2f17c6b409aa9f923c44676bc838d5aee22a342` |

Recorded digests of artifacts deleted after verification (kept in `logs/`):

| Artifact | SHA-256 | Record |
|---|---|---|
| `wd-ex2-release.img` (3 GiB flashable) | `02faaf3b39d2c3f5b24c2875dfb7b6f6a01bcfe6beec580c72ab31e23163d784` | `logs/wd-ex2-release.img.sha256` |
| `wd-ex2-release.img.7z` | `41e538c16aae7bd7578cc706a2ba0c52d5e77bd989067727fbb9f1c699c860f6` | `logs/wd-ex2-release.img.7z.sha256` |
| Superseded golden `20261129T153115Z` | see `logs/wd-golden-20261129T153115Z.tar.xz.sha256` | historical |

Rebuild the `.img` on a loop-capable Linux host (`build host`):

```sh
sudo scripts/wd-build-stick-image \
  --tarball build/wd-golden-20261129T163740Z.tar.xz \
  --out wd-ex2-release.img --size 3G
sha256sum -c logs/wd-ex2-release.img.sha256
```

## Key evidence files (hash these first when verifying state)

- `NOTES.md` (1,163 lines) — chronological session log, primary evidence.
- `AUDIT.md` — 2026-11-29 audit, live-NAS mismatch record.
- `docs/RELEASE-GATE.md` — release checklist (Hardware Pass 2 still open).
- `docs/VERIFICATION.md` — verification record.
- `docs/REBUILD-STATE.md` — handoff record for the 2026-11-29 close.
- `logs/serial-diagnostic-20261129.txt` — serial capture, wrong-stick boot.
- `dts/upstream/` — prepared mainline board DTS patch (checkpatch-clean).

## Read-first order

1. This file. 2. `SYNTHESIS.md`. 3. `DECISIONS.md` (tail). 4. `WORKLOG.md`
(tail). 5. `STATUS.md` / `docs/RELEASE-GATE.md` for live state.

## Constraints (owner-approved stops, 2026-11-29)

- Project closed 2026-11-29; nothing powered/replugged/written without a new
  explicit request. Research index + v2.0.0 source-rootfs release authorized
  2026-12-15.
- NAND flash: only after explicit approval (gate open item). None planned.
- Companion research material is read-only reference; see
  `sub_method.md` for the boundary.

## Addendum 2026-12-15 (round 2) — supersedes artifact table above

- Repo HEAD moved to `c32413cefc4fc8cbd3648c86619d9534a2361f74`
  (`docs: add structured research index and upstream mining`; parent
  `02a5ea31`). v2.0.0 tag re-pointed to this commit.
- Flashable image **rebuilt** on `build host` from
  `build/wd-golden-20261129T163740Z.tar.xz` and attached compressed to
  release EX2-Gen1-v2:

| Path | Size | SHA-256 |
|---|---|---|
| `build/wd-ex2-release.img.xz` | 369,998,648 | `c47867af73320fc010bdd79ba3022c1b646894796d5b7f0ee918b540f4b20bce` |
| rebuilt raw `wd-ex2-release.img` (3 GiB `--size 3G`, deleted after compression) | — | `5d4a55b7226ba4b4529be3e8f8ab316031b632628adbd74e40d179f1860f3557` |

  The rebuilt raw sha differs from the deleted 2026-11-29 image
  (`02faaf3b…` above) because ext4 metadata is nondeterministic — treat
  `02faaf3b…` as historical. To use: `xz -d wd-ex2-release.img.xz`, verify
  against the rebuilt sha, write whole-disk per `docs/REBUILD-STATE.md`.
- Release EX2-Gen1-v2 (`v2.0.0`) now has 5 assets: `.img.xz` + `.sha256`,
  golden tarball + `.sha256` + builder report.
- Research round 2 appended: DECISIONS D15–D18 (pwrctrl asymmetry,
  WT69P3 driver pattern, Renesas FW embedding recipe, two-patch DTS
  checklist). Archived local copies and their provenance are listed in
  `LINK_INDEX.md`.
