#!/usr/bin/env bash
# Score every unit in units/ offline and show where --threshold (0-100 scale) flips.
# Needs systemd-analyze from systemd 250 or newer. Touches nothing on the host.
set -u
cd "$(dirname "$0")/units"
for u in notes-app s_full s_strict step1 step2 step3; do
  systemd-analyze security --offline=true "./$u.service" 2>/dev/null | grep 'Overall exposure'
done
echo
for t in 5 13 62 63; do
  for u in step2 step3; do
    systemd-analyze security --offline=true --threshold="$t" "./$u.service" >/dev/null 2>&1
    echo "--threshold=$t $u.service exit=$?"
  done
done
