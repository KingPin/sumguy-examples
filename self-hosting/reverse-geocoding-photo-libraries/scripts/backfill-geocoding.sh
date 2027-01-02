#!/usr/bin/env bash
# Backfill reverse geocoding for all assets in Immich
# (re-runs metadata extraction, which includes reverse geocoding)
# Requires: curl, jq
# Usage: IMMICH_HOST=http://immich:2283 IMMICH_API_KEY=yourkey ./backfill-geocoding.sh

set -euo pipefail

IMMICH_HOST="${IMMICH_HOST:-http://localhost:2283}"
API_KEY="${IMMICH_API_KEY:?Set IMMICH_API_KEY}"
BATCH_SIZE=50
DELAY_SECONDS=2

# Search results include partners' assets, and you can only queue your own.
# A scoped API key also needs the user.read permission.
ME=$(curl -sf -H "x-api-key: $API_KEY" "$IMMICH_HOST/api/users/me" | jq -r .id)

echo "Fetching asset IDs..."
ASSET_IDS=""
PAGE=1
while [ -n "$PAGE" ]; do
  RESPONSE=$(curl -sf -X POST "$IMMICH_HOST/api/search/metadata" \
    -H "x-api-key: $API_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"page\": $PAGE, \"size\": 1000}")
  ASSET_IDS+=$(jq -r --arg me "$ME" '.assets.items[] | select(.ownerId == $me) | .id' <<< "$RESPONSE")$'\n'
  PAGE=$(jq -r '.assets.nextPage // empty' <<< "$RESPONSE")
done
ASSET_IDS=$(sed '/^$/d' <<< "$ASSET_IDS")

if [ -z "$ASSET_IDS" ]; then
  echo "No assets found."
  exit 0
fi

TOTAL=$(echo "$ASSET_IDS" | wc -l)
echo "Found $TOTAL assets. Processing in batches of $BATCH_SIZE..."

BATCH=()
COUNT=0

while IFS= read -r asset_id; do
  BATCH+=("\"$asset_id\"")
  COUNT=$((COUNT + 1))

  if [ "${#BATCH[@]}" -eq "$BATCH_SIZE" ]; then
    IDS=$(IFS=,; echo "${BATCH[*]}")
    curl -sf -X POST "$IMMICH_HOST/api/assets/jobs" \
      -H "x-api-key: $API_KEY" \
      -H "Content-Type: application/json" \
      -d "{\"assetIds\": [$IDS], \"name\": \"refresh-metadata\"}" > /dev/null
    echo "Queued batch ($COUNT / $TOTAL)..."
    BATCH=()
    sleep "$DELAY_SECONDS"
  fi
done <<< "$ASSET_IDS"

# Flush remaining
if [ "${#BATCH[@]}" -gt 0 ]; then
  IDS=$(IFS=,; echo "${BATCH[*]}")
  curl -sf -X POST "$IMMICH_HOST/api/assets/jobs" \
    -H "x-api-key: $API_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"assetIds\": [$IDS], \"name\": \"refresh-metadata\"}" > /dev/null
  echo "Queued final batch."
fi

echo "Done. Monitor job progress in the Immich admin panel."
