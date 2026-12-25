#!/usr/bin/env bash
# Usage: ./run.sh <upgrade|outage|crash|logs> <on|off>
# Builds the throwaway host, runs one scenario inside it, removes it.
set -euo pipefail
cd "$(dirname "$0")"
scenario=${1:?upgrade, outage, crash or logs} live=${2:?on or off}
name="live-restore-$scenario-$live-$$"

docker build -q -t live-restore-rig . >/dev/null
trap 'docker rm -fv "$name" >/dev/null 2>&1' EXIT
# --privileged: the rig runs its own dockerd. Do not reuse this for real workloads.
docker run -d --name "$name" --privileged --cgroupns=private \
  --tmpfs /run --tmpfs /tmp -v "$PWD:/kit:ro" live-restore-rig >/dev/null
docker exec -e SETTLE -e TARGET_DOCKER -e TARGET_CONTAINERD "$name" bash /kit/scenario.sh "$scenario" "$live"
