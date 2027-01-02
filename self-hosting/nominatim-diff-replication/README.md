# nominatim-diff-replication

Keep a self-hosted Nominatim instance up to date with OSM diff files using the built-in `nominatim replication` subcommand and a systemd timer. No cron, no silent failures.

## Prerequisites

- Docker 27.x + Compose v2
- systemd (for the timer units)
- A working Nominatim container (initial import already complete)

## Run it

### 1. Start the stack (initial import)

```bash
cp .env.example .env   # edit NOMINATIM_PASSWORD
docker compose up -d
docker compose logs -f nominatim
```

First start downloads the PBF and runs the full import — budget several hours depending on extract size.

### 2. Initialise replication state

Run once after the import completes:

```bash
docker exec nominatim sudo -u nominatim nominatim replication --project-dir /nominatim --init
```

### 3. Test a one-shot update

```bash
docker exec nominatim sudo -u nominatim nominatim replication --project-dir /nominatim --once
```

With a Geofabrik feed, `--once` can sleep for up to a day, until your data is 24 hours old. That's normal, and the timer's service waits with it.

### 4. Install the systemd timer

```bash
sudo cp scripts/nominatim-replication.service /etc/systemd/system/
sudo cp scripts/nominatim-replication.timer   /etc/systemd/system/
# edit the ntfy topic in this file first (use a long, random name)
sudo cp "scripts/nominatim-replication-failure@.service" /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now nominatim-replication.timer

# Verify timer is scheduled
systemctl list-timers nominatim-replication.timer
```

### 5. Check replication lag

```bash
chmod +x scripts/check-replication-lag.sh
./scripts/check-replication-lag.sh
# Override defaults:
# NOMINATIM_HOST=http://nominatim.lan:8080 MAX_LAG_SECONDS=86400 ./scripts/check-replication-lag.sh
```

## Notes

- The Compose file uses `mediagis/nominatim:5.3` because Nominatim 4.5 stopped getting security updates on 2026-09-12. An existing 4.5 database volume needs a migration or a fresh import before 5.3 can use it.
- `RandomizedDelaySec=900` staggers startup by up to 15 min — avoids hammering Geofabrik at exactly 3 AM UTC with every other self-hosters.
- `Persistent=true` catches up on missed runs after a reboot.
- The `OnFailure=` directive in the service unit starts `nominatim-replication-failure@.service`, which posts to ntfy.sh.
- Geofabrik regional extracts publish daily diffs only. Do not point a regional database at a planet feed. If you imported the planet and want a different feed, change `REPLICATION_URL`, run `docker compose up -d`, then run `--init` again.

[Read the article](https://sumguy.com/nominatim-diff-replication/)
