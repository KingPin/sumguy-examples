#!/usr/bin/env bash
# Offsite backup of an Immich install with restic.
# Run daily from cron or a systemd timer, after Immich's own 02:00 database dump.
set -euo pipefail

UPLOAD_LOCATION="${UPLOAD_LOCATION:-/srv/immich}"
: "${RESTIC_REPOSITORY:?set RESTIC_REPOSITORY, e.g. s3:s3.example.com/family-photos}"
: "${RESTIC_PASSWORD_FILE:?set RESTIC_PASSWORD_FILE}"
export RESTIC_REPOSITORY RESTIC_PASSWORD_FILE

# 1. Export album and person membership as plain symlink folders, one folder per
#    Immich user. A failure here must not block the offsite copy.
export_failed=0
[ -n "${IMMICH_EXPORT_KEYS:-}" ] || { echo "IMMICH_EXPORT_KEYS is not set, no album export" >&2; export_failed=1; }
for entry in ${IMMICH_EXPORT_KEYS:-}; do
  IMMICH_API_KEY="${entry#*:}" python3 "$(dirname "$0")/export_metadata.py" \
    --out "$UPLOAD_LOCATION/export/${entry%%:*}" --prefix-to "$UPLOAD_LOCATION" || export_failed=1
done

# 2. Originals, the database dumps, and the export. Skip thumbs and encoded-video
#    (Immich regenerates both).
cd "$UPLOAD_LOCATION"
mkdir -p export
restic backup --tag immich library upload profile backups export

# 3. Keep 7 daily, 8 weekly, 12 monthly, 5 yearly snapshots, then verify.
restic forget --tag immich --keep-daily 7 --keep-weekly 8 --keep-monthly 12 --keep-yearly 5 --prune
restic check --read-data-subset=5%

# Exit non-zero so the scheduler reports a failed export.
exit "$export_failed"
