#!/usr/bin/env bash
# Poke a Valetudo robot over its REST API (no MQTT, no Home Assistant needed).
# Usage: ROBOT=192.168.1.50 ./valetudo-rest.sh state|segments|start|home|clean <id> [<id>...]
set -euo pipefail
ROBOT="${ROBOT:?set ROBOT to the robot IP or hostname}"
API="http://${ROBOT}/api/v2/robot"
# If you enabled basic auth in Valetudo, set AUTH=user:password
CURL=(curl -fsS ${AUTH:+-u "$AUTH"} -H 'Content-Type: application/json')

case "${1:-state}" in
  state)
    # Status, battery, fan speed and friends, as attributes
    "${CURL[@]}" "$API/state/attributes" ;;
  segments)
    # Room IDs and names. You need these IDs for segment cleaning.
    "${CURL[@]}" "$API/capabilities/MapSegmentationCapability" ;;
  start|stop|pause|home)
    "${CURL[@]}" -X PUT -d "{\"action\":\"$1\"}" "$API/capabilities/BasicControlCapability"; echo
    echo "sent $1" ;;
  clean)
    shift
    [ $# -gt 0 ] || { echo "give at least one segment id" >&2; exit 1; }
    ids=$(printf '"%s",' "$@"); ids="[${ids%,}]"
    "${CURL[@]}" -X PUT \
      -d "{\"action\":\"start_segment_action\",\"segment_ids\":${ids},\"iterations\":1,\"customOrder\":true}" \
      "$API/capabilities/MapSegmentationCapability"; echo
    echo "cleaning segments ${ids}" ;;
  *) echo "unknown command: $1" >&2; exit 1 ;;
esac
