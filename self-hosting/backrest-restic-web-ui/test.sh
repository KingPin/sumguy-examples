#!/usr/bin/env bash
# End-to-end check: start Backrest, run the plan through the API, then prove
# the repository is a plain restic repo by restoring it with the restic CLI.
set -euo pipefail
cd "$(dirname "$0")"

./setup.sh
docker compose up -d

echo "waiting for /readyz ..."
for _ in $(seq 1 60); do
  [[ "$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:9898/readyz)" == 200 ]] && break
  sleep 1
done
curl -fsS http://127.0.0.1:9898/readyz; echo

# The API rejects anonymous calls once a user exists.
anon=$(curl -s -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:9898/v1.Backrest/GetOperations \
  -H 'Content-Type: application/json' --data '{}')
[[ "$anon" == 401 ]] || { echo "expected 401 for anonymous API call, got $anon"; exit 1; }

# Blocks until the backup finishes. 200 means the snapshot succeeded.
curl -fsS -X POST http://127.0.0.1:9898/v1.Backrest/Backup \
  -H 'Content-Type: application/json' --data '{"value": "local-userdata"}' \
  -u "admin:$(cat secrets/admin-password)"; echo

# No Backrest involved from here on: plain restic against the same repository.
restic_in() { docker exec -e RESTIC_PASSWORD_FILE=/run/secrets/repo-password backrest restic -r /repos/local "$@"; }
restic_in snapshots
docker exec backrest rm -rf /tmp/drill
restic_in restore latest --target /tmp/drill
docker exec backrest diff -r /userdata /tmp/drill/userdata
echo "PASS: restore drill matches the source"
