# ansible-pull + a systemd timer

A small config repo that a machine pulls from git and applies to itself every 30 minutes. No control node, no inbound SSH.

Companion to the article: https://sumguy.com/ansible-pull-systemd-timer/

## Layout

```text
local.yml            playbook: base packages, an admin user, unattended upgrades, a login banner
templates/motd.j2    banner template
bootstrap.sh         one-time setup: git, a venv with ansible-core, first run, enable the timer
ansible-pull.service oneshot unit that runs ansible-pull against your repo
ansible-pull.timer   boot + every 30 min after the last run, with a random delay
```

Put all of these at the root of your own config repo. `bootstrap.sh` copies the two unit files from the checkout into `/etc/systemd/system/`.

## Prerequisites and tested versions

- Debian or Ubuntu target (the playbook uses `ansible.builtin.apt`), run as root
- Python 3.11 or newer (Debian 12, Raspberry Pi OS Bookworm, Ubuntu 24.04 or later)
- The bootstrap script installs `git`, `openssh-client`, `python3-venv`, and ansible-core into `/opt/ansible`: 2.19.15 on Python 3.11, 2.21.7 on 3.12, 2.22.1 on 3.13

Tested December 2026 in a `debian:trixie` container (Python 3.13) with ansible-core 2.22.1, using a local `file://` repo. On 2027-01-02, `bootstrap.sh` also ran to completion in `debian:bookworm-slim` (ansible-core 2.19.15), `ubuntu:24.04` (2.21.7) and `debian:trixie-slim` (2.22.1), with `systemctl` stubbed out and a local repo. The private-key path was not exercised. The containers have no systemd, so the unit files were not started there. Read them against `systemd.timer(5)` and test on a real box.

## How to run

1. Copy these files to a git repo you control and push to a branch named `main`.
2. Copy `bootstrap.sh` to the new machine.
3. Run it as root. It writes your `REPO_URL` and `BRANCH` into a systemd drop-in, so the unit file needs no edits:

   ```bash
   REPO_URL=https://github.com/you/homelab-config.git bash bootstrap.sh
   ```

4. Watch runs: `journalctl -u ansible-pull.service -f`
5. Check the schedule: `systemctl list-timers ansible-pull.timer`

Dry run. The playbook makes no changes, but the checkout in `/var/lib/ansible-pull` is still created or updated:

```bash
/opt/ansible/bin/ansible-pull -U https://github.com/you/homelab-config.git -C main -d /var/lib/ansible-pull --clean --check
```

Private repo: create the key first (`mkdir -p -m 700 /root/.ssh && ssh-keygen -t ed25519 -N '' -f /root/.ssh/deploy_key`), add the public half to the repo as a read-only deploy key, then run `bootstrap.sh` with the SSH URL and `PRIVATE_KEY=/root/.ssh/deploy_key`.

## Notes

- The checkout directory is owned by ansible-pull. Do not edit files in it. `--clean` discards local changes.
- This kit sets no secrets. For encrypted values see https://sumguy.com/ansible-vault-vs-sops/
