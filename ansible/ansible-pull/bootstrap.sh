#!/usr/bin/env bash
# One-time setup for a fresh Debian/Ubuntu box. Run as root.
# Usage: REPO_URL=https://github.com/you/homelab-config.git ./bootstrap.sh
set -euo pipefail

REPO_URL="${REPO_URL:?set REPO_URL to your config repo}"
BRANCH="${BRANCH:-main}"
ANSIBLE_CORE_VERSION="${ANSIBLE_CORE_VERSION:-2.22.1}"
VENV=/opt/ansible

apt-get update
apt-get install -y git python3-venv

python3 -m venv "$VENV"
"$VENV/bin/pip" install --quiet "ansible-core==${ANSIBLE_CORE_VERSION}"

# First run by hand so failures are visible in the terminal.
"$VENV/bin/ansible-pull" -U "$REPO_URL" -C "$BRANCH" -d /var/lib/ansible-pull

# Hand over to the timer. The unit files live at the root of the config repo.
install -m 0644 /var/lib/ansible-pull/ansible-pull.service /etc/systemd/system/
install -m 0644 /var/lib/ansible-pull/ansible-pull.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now ansible-pull.timer
