#!/usr/bin/env bash
# Smoke test: is the cache up, does DNS point at it, and does a repeat download HIT?
# Usage: ./check-cache.sh 192.168.1.50 [dns-server]
set -euo pipefail
CACHE_IP=${1:?usage: $0 <cache-ip> [dns-server]}
DNS=${2:-}

echo "== heartbeat"
curl -s -o /dev/null -w '%{http_code}\n' "http://${CACHE_IP}/lancache-heartbeat"   # expect 204

echo "== DNS override for Steam"
if [ -n "$DNS" ]; then
  dig +short lancache.steamcontent.com "@${DNS}"
else
  dig +short lancache.steamcontent.com
fi   # expect the cache IP

echo "== MISS then HIT (7 MB Microsoft CDN file, same nginx cache path Steam uses)"
for _ in 1 2; do
  curl -s -o /dev/null -D - -w 'time %{time_total}s\n' \
    -H 'Host: officecdn.microsoft.com' "http://${CACHE_IP}/pr/wsus/setup.exe" \
    | grep -i -E '^x-upstream-cache-status|^time'
done
