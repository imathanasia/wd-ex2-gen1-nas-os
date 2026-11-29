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
newbie recovery, so network exposure must be controlled externally.
