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
- `git` and Python 3 with `venv`
- ansible-core 2.22.1 (installed into `/opt/ansible` by the bootstrap script)

Tested December 2026 in a `debian:trixie` container (Python 3.13) with ansible-core 2.22.1, using a local `file://` repo. The container has no systemd, so the unit files were not started there. Read them against `systemd.timer(5)` and test on a real box.

## How to run

1. Copy these files to a git repo you control and push to a branch named `main`.
2. Edit `REPO_URL` in `ansible-pull.service`.
3. On a fresh machine, as root:

   ```bash
   REPO_URL=https://github.com/you/homelab-config.git ./bootstrap.sh
   ```

4. Watch runs: `journalctl -u ansible-pull.service -f`
5. Check the schedule: `systemctl list-timers ansible-pull.timer`

Dry run. The playbook makes no changes, but the checkout in `/var/lib/ansible-pull` is still created or updated:

```bash
/opt/ansible/bin/ansible-pull -U https://github.com/you/homelab-config.git -C main -d /var/lib/ansible-pull --clean --check
```

Private repo: use an SSH URL and a read-only deploy key, then add `--private-key /root/.ssh/deploy_key --accept-host-key` to the `ExecStart` line.

## Notes

- The checkout directory is owned by ansible-pull. Do not edit files in it. `--clean` discards local changes.
- This kit sets no secrets. For encrypted values see https://sumguy.com/ansible-vault-vs-sops/
