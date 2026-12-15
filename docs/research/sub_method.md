# sub_method — research indexing method (adopted 2026-12-15)

Single-writer evidence note. Records the indexing method this area uses,
adapted from a mature embedded-Linux research practice. Methods only —
no external content copied or executed.

## File roles (`docs/research/`)

`STATE_SNAPSHOT.md` (generated hashes of key evidence files, run/read
first) → `SYNTHESIS.md` (current belief; synthesis = belief, subs =
evidence) → `DECISIONS.md` (append-only ledger `# | Date | Hypothesis |
Evidence | Action | Result | Next`; negative results are first-class) →
`WORKLOG.md` (dated operations log, tail-read each session) →
`SOURCES.md` (auto-collected `origin-file: URL` index) → `LINK_INDEX.md`
(curated `URL - what - why`, grouped by topic) + `sub_*.md` single-writer
evidence notes per topic, never modified after delivery except dated
corrections.

Provenance rules (see `PROCESS.md`): exact URL + one-line description +
fact supported; short verbatim quotes for load-bearing facts; speculation
marked explicitly; weak negatives name the site searched. Search
finds record search-engine name + keywords (`LINK_INDEX.md` §Search
records). Raw command logs use the harvest wrapper format
`===== <cmd> =====` … `__K<ts>__$?` exit-code markers.

## Transferable methods (patterns, re-implemented locally if needed)

- Snapshot-first reading order; append-only decision ledger.
- Magic/signature scanner pattern for binary dumps — retarget signatures
  to Marvell NAND/squashfs/uImage magics (`hsqs`, `UBI#`, xz, gzip, uImage
  `0x27051956`) for EX2 dumps.
- UART watcher pattern (listen-only O_RDONLY, raw byte capture plus
  wall-clock-stamped log; rung-ladder safety protocol with dry-run) —
  only if a serial adapter is wired; EX2 normal ownership is serial-free.
- Per-chunk CRC verification for NAND evidence uploads (device-computed
  vs host-computed per chunk).
- Command-batch-with-unique-markers over SSH: verify host identity, then
  read-only batches with unique end markers.
- String/xref→function skeleton (map ELF PT_LOAD offsets to VAs, find
  xrefs/enclosing functions) — algorithm only, retargeted per arch.

## Out of scope

- No foreign firmware blobs, crypto/key material, or vendor register maps.
- No copied scripts, device names, or prompt strings from elsewhere.
- No live use of external tools against hardware without explicit
  approval.

## Follow-up tooling (deferred)

- `scripts/research/snapshot_state.sh` — hash key evidence files into
  `STATE_SNAPSHOT.md`.
- `scripts/research/scan.py` — EX2 signature scanner for NAND/squashfs/uImage.

Neither is built yet; index first, tools when a live task needs them.
