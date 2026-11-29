# Web UI

The live dashboard runs at `/` on the NAS. It reads `/diag.json` and
`http://<host>:8081/api/status` every 15 seconds, with `/status.json` as a
fallback. Service switches use `http://<host>:8081/api/toggle`.

The top bar holds the name, current host and a search box. The left rail shows
the core service count, CPU temperature, fan speed, memory, load, storage use,
RAID state and disk temperatures. Every value in the rail comes from the live
status files.

The main area opens with an Operations card that summarizes active services,
capacity and signal state, and opens the Operations deck. The action tiles are
Files, Photos, Music, AdGuard, Storage and Help. A tile dims when its service is
stopped. The NAS tools card links to Storage manager, Recovery and Help. The
service list below has switches for non-critical units; critical units show a
"managed" badge and cannot be stopped from the web page.

The Operations deck is a client-side panel with a service orbit, capacity dial,
a locally stored signal timeline and quick links. Its small WebGL signal field
is served locally, starts only while the deck is open, and respects
`prefers-reduced-motion`.

The library strip points to local folders and their apps. It also dims when the
related service is stopped.

The page uses `location.hostname` for every link, so an IP change does not break
the dashboard. The layout collapses to one column on a phone, with the status
rail first.

The recovery installer is a separate page served from the NAND rescue image.
See `rescue/setup/index.html` in this repo and `INSTALL-START-HERE.md` for the
steps to reach it.
