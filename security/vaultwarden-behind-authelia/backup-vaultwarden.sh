#!/usr/bin/env bash
# Nightly Vaultwarden + Authelia backup. Run as root.
# Never `cp` a live SQLite file; use the backup API for a consistent snapshot.
set -euo pipefail
umask 077

STACK_DIR="/path/to/your/stack"   # the folder that holds compose.yaml
BACKUP_DIR="/mnt/offsite/vaultwarden-backups"
DATE=$(date +%Y%m%d-%H%M%S)
DEST="$BACKUP_DIR/$DATE"
DATA_DIR=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/data"}}{{.Source}}{{end}}{{end}}' vaultwarden)

mkdir -p "$DEST"

sqlite3 "$DATA_DIR/db.sqlite3" ".backup '$DEST/db.sqlite3'"

# rsa_key signs every session token. Lose it and everyone is logged out.
cp "$DATA_DIR/rsa_key.pem" "$DEST/"

# These only exist once you've saved admin settings, attached a file, or made a file Send.
for item in config.json attachments sends; do
  if [ -e "$DATA_DIR/$item" ]; then cp -a "$DATA_DIR/$item" "$DEST/"; fi
done

# Authelia's Postgres holds the TOTP secrets for every enrolled user.
docker exec authelia_postgres pg_dump -U authelia authelia \
  | gzip > "$DEST/authelia.sql.gz"

# Without storage_encryption_key that dump is unreadable, so keep the config too.
cp -a "$STACK_DIR/authelia" "$DEST/authelia-config"
cp "$STACK_DIR/compose.yaml" "$STACK_DIR/Caddyfile" "$DEST/"

find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d -mtime +30 -exec rm -rf {} +

echo "Backup complete: $DATE"
