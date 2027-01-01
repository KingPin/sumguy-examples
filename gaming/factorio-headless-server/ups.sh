#!/usr/bin/env bash
# Measure updates per second over 10 s. 60 is full speed, 0 is paused.
# Uses a script command, which permanently disables achievements on that save.
# Run it against a COPY of your world.
set -euo pipefail
if [ "${1:-}" != "--i-know" ]; then
  echo "This disables achievements on the running save. Re-run with --i-know." >&2
  exit 1
fi
tick() { docker exec factorio rcon '/sc rcon.print(game.tick)' | grep -m1 '[0-9]'; }
tick >/dev/null || true   # first script command only prints the achievements warning
a=$(tick); s=$(date +%s%N); sleep 10; b=$(tick); e=$(date +%s%N)
awk -v d=$((b - a)) -v t=$((e - s)) 'BEGIN { printf "%.1f UPS\n", d * 1e9 / t }'
