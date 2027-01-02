#!/usr/bin/env bash
# Check Nominatim replication lag via the status endpoint.
# Exits non-zero if the API is unreachable or the data is older than MAX_LAG_SECONDS.

set -euo pipefail

NOMINATIM_HOST="${NOMINATIM_HOST:-http://localhost:8080}"
MAX_LAG_SECONDS="${MAX_LAG_SECONDS:-172800}"   # 48 hours default

LAG=$(curl -fsS "${NOMINATIM_HOST}/status?format=json" \
  | python3 -c "import sys,json,datetime as dt; d=json.load(sys.stdin); u=dt.datetime.fromisoformat(d['data_updated']); print(int((dt.datetime.now(dt.timezone.utc)-u).total_seconds()))")

if [ "$LAG" -gt "$MAX_LAG_SECONDS" ]; then
  echo "ALERT: Nominatim replication lag is ${LAG}s (over $((MAX_LAG_SECONDS/3600))h)"
  exit 1
fi

echo "OK: lag is ${LAG}s ($((LAG/3600))h)"
