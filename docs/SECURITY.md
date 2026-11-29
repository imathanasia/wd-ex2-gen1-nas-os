# Security notes

## NFS2ROOT (CVE-2026-99362)

The kernel version used by this project is `6.12.117-wdnas`. Upstream
Linux 6.12.117 contains the fix for CVE-2026-99362, but this is a custom
kernel and its source provenance cannot be verified from the shipped image.

The unsafe condition requires an in-kernel NFS server with NFSv4.1 or 4.2
enabled and TCP/2049 reachable. This NAS runs `nfs-server` to export `/srv/nas`,
so it is exposed until kernel provenance is proven or the protocol versions
are disabled.

Golden images now install `/etc/nfs.conf.d/99-nfs2root.conf`:

```ini
[nfsd]
vers4.1=n
vers4.2=n
```

This keeps NFSv4.0 available and disables the vulnerable code path. Restart
`nfs-kernel-server` after installing the config. If NFSv4.1/4.2 are required,
restrict TCP/2049 to trusted clients with a firewall and verify the kernel
contains the upstream fix before re-enabling them.

Check on a running device:

```sh
cat /proc/fs/nfsd/versions
cat /etc/nfs.conf.d/99-nfs2root.conf
ss -ltn 'sport = :2049'
```

## Default credentials

The documented demo credentials are for a trusted LAN only. Change them before
exposing the NAS to the internet. Password root SSH is intentional for
newbie recovery, so network exposure must be controlled externally. The same
table is published on the device at `/help.html` and in the repository README.

| Service | Where | User | Default password |
|---|---|---|---|
| SSH / Linux / rescue | port 22, serial | `root` | `wdnas2026` (no key) |
| Samba share `nas` | `\\host\nas`, `smb://host/nas` | `nas` | `1234` |
| FileBrowser | `:8080` | `admin` | `WdNas2026Admin` |
| AdGuard Home | `:3000` | `admin` | `WdNasGuard2026` |
| Storage manager / service API | `/storage.html`, `:8081` | `admin` | `WdNasControl2026` |
| Transmission | `:9091` | `nas` | `1234` |
| Copyparty | `:3923` (on demand) | `nas` | `1234` (`/etc/copyparty.conf`) |
| Navidrome | `:4533` (on demand) | — | No shipped password — create the first admin on first visit. |
| Glances | `:61208` (on demand) | none shipped | No web login; set auth before exposure. |
| Syncthing / CUPS / minidlna / NFS | on-demand GUIs and shares | none shipped | No default web login; restrict by network. |

Verify Copyparty's account block with `cat /etc/copyparty.conf` and
Transmission's RPC user with `grep rpc-username /etc/transmission-daemon/settings.json`
after changing defaults.
