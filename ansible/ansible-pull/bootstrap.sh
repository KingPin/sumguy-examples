#!/usr/bin/env bash
# One-time setup for a fresh Debian/Ubuntu box. Run as root.
# Usage: REPO_URL=https://github.com/you/homelab-config.git bash bootstrap.sh
# Private repo: REPO_URL=git@github.com:you/homelab-config.git PRIVATE_KEY=/root/.ssh/deploy_key bash bootstrap.sh
set -euo pipefail

REPO_URL="${REPO_URL:?set REPO_URL to your config repo}"
BRANCH="${BRANCH:-main}"
PRIVATE_KEY="${PRIVATE_KEY:-}"   # path to a deploy key, private repos only
VENV=/opt/ansible

apt-get update
apt-get install -y git openssh-client python3-venv

# Each ansible-core series has a minimum Python, so pick by what the distro ships.
case "$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])')" in
  3.11) DEFAULT_CORE=2.19.15 ;;       # Debian 12, Raspberry Pi OS Bookworm
  3.12) DEFAULT_CORE=2.21.7 ;;        # Ubuntu 24.04
  3.1[3-9]) DEFAULT_CORE=2.22.1 ;;    # Debian 13
  *) echo "need Python 3.11 or newer" >&2; exit 1 ;;
esac
ANSIBLE_CORE_VERSION="${ANSIBLE_CORE_VERSION:-$DEFAULT_CORE}"

python3 -m venv "$VENV"
"$VENV/bin/pip" install --quiet "ansible-core==${ANSIBLE_CORE_VERSION}"

PULL_OPTS=""
if [[ -n "$PRIVATE_KEY" ]]; then
  PULL_OPTS="--private-key $PRIVATE_KEY --accept-host-key"
fi

# First run by hand so failures are visible in the terminal.
# PULL_OPTS is unquoted on purpose: it holds several flags.
"$VENV/bin/ansible-pull" -U "$REPO_URL" -C "$BRANCH" -d /var/lib/ansible-pull --clean $PULL_OPTS

# Hand over to the timer. The unit files live at the root of the config repo.
install -m 0644 /var/lib/ansible-pull/ansible-pull.service /etc/systemd/system/
install -m 0644 /var/lib/ansible-pull/ansible-pull.timer /etc/systemd/system/
# A drop-in gives the timer runs the same repo, branch and key as the first run.
mkdir -p /etc/systemd/system/ansible-pull.service.d
cat > /etc/systemd/system/ansible-pull.service.d/local.conf <<EOF
[Service]
Environment="REPO_URL=$REPO_URL"
Environment="BRANCH=$BRANCH"
Environment="PULL_OPTS=$PULL_OPTS"
EOF
systemctl daemon-reload
systemctl enable --now ansible-pull.timer
