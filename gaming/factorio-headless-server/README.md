# Factorio headless server in Docker

A pinned Factorio server with a verified backup script and a UPS (updates per second) check.

Article: https://sumguy.com/factorio-headless-server/

## Files

| File | What it does |
|---|---|
| `compose.yaml` | Factorio 2.1.28, Space Age mods off, only the game's UDP port published |
| `config/server-settings.json` | Private server, password, autosave every 5 minutes, 12 slots |
| `backup.sh` | Triggers a save over RCON, waits for it to finish, copies and tests the zip, keeps 14 |
| `ups.sh` | Measures UPS over 10 seconds. Disables achievements on the running save |

## Prerequisites

- Docker with Compose v2, plus `python3` on the host (zip check in `backup.sh`)
- Tested on Docker 29.10.1 with `factoriotools/factorio:stable-2.1.28`, x86-64, 2027-01-01

## Run it

```bash
mkdir -p data/config
cp config/server-settings.json data/config/
# edit game_password in data/config/server-settings.json
# set PUID/PGID in compose.yaml to your `id -u` / `id -g`
docker compose up -d
docker compose logs -f
./backup.sh
```

## Restore

```bash
docker compose stop
d=aside/$(date +%Y%m%d-%H%M%S)
mkdir -p "$d" && mv data/saves/*.zip "$d"/
cp backups/factorio-<stamp>.zip data/saves/homelab.zip
docker compose up -d
```

## Notes

- Set `DLC_SPACE_AGE` to `"true"` only if everyone who joins owns Space Age.
- The image prints the RCON password in `docker logs`. Redact it before sharing a log, and leave port 27015 unpublished.
