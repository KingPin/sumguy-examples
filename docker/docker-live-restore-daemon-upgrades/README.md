# Docker live-restore test rig

Companion files for [Docker live-restore: Upgrade Without Stops](https://sumguy.com/docker-live-restore-daemon-upgrades/).

## What it does

Builds a throwaway "host" (Debian 13, systemd, Docker Engine 29.10.0 from Docker's apt repo), starts four containers inside it, then takes the daemon away while polling the same nginx over four paths: published port on localhost, published port on the host IP, container IP, and container name.

| Scenario | What happens to the daemon |
| --- | --- |
| `upgrade` | `apt-get install` of Docker 29.10.2 and containerd.io 2.4.3 |
| `outage` | `systemctl stop`, 8 seconds of nothing, `systemctl start` |
| `crash` | `kill -9` on `dockerd` |
| `logs` | Daemon stopped while a container logs about 500 lines per second |

## Prerequisites

- Docker Engine on a Linux x86_64 host with cgroup v2. Tested on Docker 29.10.1.
- Permission to run a `--privileged` container. The rig runs its own `dockerd`; your host daemon is not modified.

## Run

```bash
./run.sh upgrade on
./run.sh upgrade off
./run.sh outage on
./run.sh crash on
./run.sh logs on
```

Each run takes under a minute after the first build and removes its container on exit. To remove the image: `docker rmi live-restore-rig`.

To test a different starting version, change the `DOCKER_VERSION` and `CONTAINERD_VERSION` build args in the `Dockerfile`. To change the target, export `TARGET_DOCKER` and `TARGET_CONTAINERD`. `SETTLE` sets how many seconds the script keeps probing after the daemon returns.

## Notes

- `daemon.json` is the whole config. Copy the key into your existing file; do not overwrite it.
- Debian container images ship `/usr/sbin/policy-rc.d`, which blocks package scripts from restarting services. The `Dockerfile` removes it. With it in place, the upgrade "passes" while the old daemon keeps running.
- `results/` holds one run of each scenario, captured 2026-12-25. Counts vary between runs.
- The `sleep` containers ignore `SIGTERM`, so runs with live-restore off include Docker's 10-second stop timeout.
