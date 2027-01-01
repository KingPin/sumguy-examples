#!/usr/bin/env bash
# Save the running world, copy the newest save out, verify the zip, keep the last 14.
set -euo pipefail
cd "$(dirname "$0")"
KEEP=14
mkdir -p backups

since=$(date -u +%Y-%m-%dT%H:%M:%SZ)
docker exec factorio rcon /server-save >/dev/null

# The save runs after the RCON call returns, so wait for the log line.
for _ in $(seq 60); do
  docker logs --since "$since" factorio 2>&1 | grep -q 'Saving finished' && break
  sleep 1
done
docker logs --since "$since" factorio 2>&1 | grep -q 'Saving finished' \
  || { echo "save did not finish within 60s" >&2; exit 1; }

newest=$(ls -t data/saves/*.zip | head -n 1)
out="backups/factorio-$(date +%Y%m%d-%H%M%S).zip"
cp "$newest" "$out"
# `python3 -m zipfile -t` exits 0 on a CRC error, so call testzip() directly.
python3 -I -c 'import sys, zipfile; sys.exit(zipfile.ZipFile(sys.argv[1]).testzip() is not None)' "$out" \
  || { echo "corrupt copy: $out" >&2; rm -f -- "$out"; exit 1; }
ls -t backups/factorio-*.zip | tail -n +$((KEEP + 1)) | xargs -r rm --
echo "ok: $out"
