# needrestart vs dnf needs-restarting

Find the services that still run old library code after `apt upgrade` or `dnf upgrade`, and tell when a reboot is due. `test.sh` swaps the OpenSSL library under a running sshd in a Debian container and a Fedora container (systemd as PID 1) and checks what each tool reports.

Article: https://sumguy.com/needrestart-vs-needs-restarting/

## What is in here

| File | Purpose |
| --- | --- |
| `check-restarts.sh` | report-only check for both families. Exit 0 nothing pending, 1 services need a restart, 2 reboot needed, 3 could not check |
| `needrestart/50-autorestart.conf` | `/etc/needrestart/conf.d/` drop-in: restart flagged services automatically |
| `needrestart/60-never-restart.conf` | drop-in: services needrestart must never restart on its own (`override_rc`) |
| `Dockerfile.debian` | Debian trixie with systemd, needrestart, openssh-server, cron |
| `Dockerfile.fedora` | Fedora with systemd, openssh-server, dnf5-plugins |
| `test.sh` | host-side driver: builds both images, runs every check |
| `output.txt` | captured output of the run below |

## Prerequisites and tested versions

Docker with permission to run a privileged container. Tested 2026-12-14 on Docker 29.10.1:

- Debian 13 trixie, needrestart 3.11 (package 3.11-1.1~deb13u2)
- Fedora 45, dnf5 5.4.6, dnf5-plugins 5.4.6
- Also checked by hand: AlmaLinux 10.3 (dnf 4.20, dnf-plugins-core 4.7), Ubuntu 24.04 (needrestart 3.6-7ubuntu4.6) and 26.04 (3.11-1ubuntu2.26.04.1)

## Run it

```bash
./test.sh
```

Exit code is 0 when every check passes. Nothing touches the host: all installs and restarts happen inside the two containers, which are removed at the end.

To use the check on a real host, copy `check-restarts.sh` and run it as root (needrestart reads `/proc/<pid>/maps` of every process):

```bash
sudo ./check-restarts.sh || echo "$(hostname) needs attention"
```

## Notes

- `needrestart -b` exits 0 even when it lists services, so the script parses the `NEEDRESTART-SVC` lines. `needrestart -p` (Nagios mode) exits 1 when services are pending.
- In a container, needrestart reports the host kernel, so its kernel status is meaningless there.
- dnf4 (RHEL/AlmaLinux 10) ignored a `dnf reinstall openssl-libs` for the reboot hint but flagged a real glibc upgrade. Test alerting with a real upgrade.
