# systemd-oomd vs earlyoom: test kit

Companion files for [systemd-oomd vs earlyoom: Who Gets Killed?](https://sumguy.com/systemd-oomd-vs-earlyoom/).
The scripts run a machine out of memory on purpose, once per killer, and record what died and how long a bystander web service stalled.

**Run this in a throwaway VM only.** The scripts stop services named `leak` and `web`, delete the drop-in directories `/etc/systemd/system/-.slice.d` and `/etc/systemd/system/system.slice.d`, and `docker-case.sh` removes containers named `hog` and `calm`.

## Files

| File | What it is |
|---|---|
| `run-case.sh` | One test: kernel only, earlyoom, `earlyoom -s 100`, or systemd-oomd with default, 50%/20s, or 10%/10s policy |
| `docker-case.sh` | The same idea with a container that has `--restart unless-stopped` |
| `leak.py` | Parent that forks a worker leaking memory at a fixed rate |
| `thrash.py` | Parent that forks a worker with a fixed working set larger than RAM |
| `web.py`, `probe.py` | Bystander web service and the probe that times it |
| `batch.slice` | A slice for expendable workloads that systemd-oomd may kill |
| `results/` | Raw output of the benchmark, Docker, and dry-run tests |

## Prerequisites

- A VM with 2 GB of RAM and 2 vCPUs, cgroups v2, and a 1 GB swap file at `/swapfile` for the swap cases
- `earlyoom`, `systemd-oomd`, `python3`, and `docker.io` for `docker-case.sh`

Tested on Debian 13 (kernel 6.12.122, systemd 257.13, earlyoom 1.8.2) in QEMU/KVM. The "slow disk" runs used these QEMU drive options: `cache=none,throttling.iops-total=300,throttling.bps-total=60000000`.

If the VM runs Docker, check that its bridge subnet does not overlap the network you SSH in from.

## Run it

```bash
sudo systemctl disable earlyoom
sudo ./run-case.sh kernel 80 leak.py 100
sudo ./run-case.sh earlyoom 80 leak.py 100
sudo ./run-case.sh oomd-tuned 80 leak.py 100
sudo ./run-case.sh earlyoom-s100 60 thrash.py 2000 0
sudo ./run-case.sh oomd-low 60 thrash.py 2000 0
sudo docker pull python:3-alpine
sudo ./docker-case.sh earlyoom
sudo ./docker-case.sh batch-slice
```

## Notes on the method

- `leak.service` runs with `OOMPolicy=continue`, so the parent survives a kernel kill of the worker. With the systemd default, `OOMPolicy=stop`, a kernel OOM kill stops the whole service.
- Journal lines are filtered by second, so a line from the previous case can show up at the top of the next one. Match the timestamps.
- In the `oomd-default` case, the Debian package policy covers `user@.service` only, so nothing watches `system.slice`.
