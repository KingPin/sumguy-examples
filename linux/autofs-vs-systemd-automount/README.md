# autofs vs systemd automount: mount NAS shares on demand

Companion files for [Autofs vs systemd Automount for NAS Shares](https://sumguy.com/autofs-vs-systemd-automount/).
Two ways to mount an NFS or SMB share the first time something touches the path, and unmount it after it sits idle.

## Files

| File | What it is |
|---|---|
| `autofs/nas.autofs` | Master map drop-in for `/etc/auto.master.d/` (file name must end in `.autofs`) |
| `autofs/auto.nas` | Indirect NFS map: two explicit keys plus a `*` / `&` wildcard |
| `autofs/auto.cifs` | Indirect SMB map using a credentials file |
| `autofs/nas.cred.example` | Credentials file template for `mount.cifs` |
| `systemd/fstab.example` | `/etc/fstab` lines using `x-systemd.automount` and `x-systemd.idle-timeout` |
| `systemd/mnt-media.mount` / `mnt-media.automount` | The same NFS mount as native unit files |
| `test.sh` | Runs both approaches in throwaway privileged Docker containers and checks mount-on-access and idle expiry |

## Prerequisites

- Docker (for `test.sh` only). The test needs `--privileged` containers.
- For real use: `autofs` plus `nfs-common`/`nfs-utils` and `cifs-utils` on the client, or just systemd for the fstab route.

Tested December 2026 in Debian 13 containers: autofs 5.1.9 (the Debian package; upstream is at 5.2.1) and systemd 257.

## Run the test

```bash
./test.sh
```

NFS and CIFS need kernel modules that a stock CI host or container often lacks, so the live mounts in the test use a bind source instead. That exercises map syntax, wildcard keys, browse mode, direct maps, and idle expiry. It does not exercise the NFS or CIFS mount helpers, so behaviour when the NAS is offline is not covered. The shipped NFS/CIFS maps, unit files, and fstab lines are parsed but not mounted. The script checks:

1. autofs `browse` lists explicit keys without mounting them.
2. An explicit key and a wildcard key both mount on first access.
3. A key with no source returns an error instead of mounting.
4. autofs unmounts idle shares after `--timeout`.
5. A direct map (`/-`) mounts a full path on access.
6. `automount -m` reads every key in the shipped `auto.nas` and `auto.cifs`.
7. The fstab route and the native unit route both mount on access and unmount after the idle timeout.
8. The shipped unit files pass `systemd-analyze verify`, and `systemd-fstab-generator` turns the shipped fstab lines into `.automount` units with `TimeoutIdleSec=5min`.

Both containers are removed on exit.

## Installing for real

autofs:

1. `sudo apt install autofs nfs-common cifs-utils` (Debian/Ubuntu) or `sudo dnf install autofs nfs-utils cifs-utils` (Fedora).
2. Edit `nas.lan` and the export paths, then copy `nas.autofs` to `/etc/auto.master.d/` and the maps to `/etc/`.
3. For SMB: copy `nas.cred.example` to `/etc/nas.cred`, fill it in, `chmod 600` it.
4. `sudo systemctl enable --now autofs`, then `sudo systemctl reload autofs` (Debian and Ubuntu start the service at install, so the reload is what loads your maps), then `ls /mnt/nas/media`.

systemd:

1. Append the `fstab.example` lines to `/etc/fstab` (or copy the two unit files to `/etc/systemd/system/`).
2. `sudo systemctl daemon-reload`
3. fstab route: `sudo systemctl start mnt-media.automount` (boot pulls it in after that). Unit route: `sudo systemctl enable --now mnt-media.automount`.
4. `ls /mnt/media`

Do not run both tools on the same mount point.
