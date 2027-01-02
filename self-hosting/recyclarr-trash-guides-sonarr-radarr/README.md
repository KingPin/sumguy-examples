# Recyclarr + TRaSH Guides Kit

A working Docker Compose service and config that syncs TRaSH Guides quality profiles, custom formats, and quality sizes into an existing Sonarr and Radarr. Nothing gets clicked by hand, and guide updates arrive on a daily schedule.

📖 **Full article:** [Recyclarr: TRaSH Guides for Sonarr/Radarr](https://sumguy.com/recyclarr-trash-guides-sonarr-radarr/)

## What This Is

| File | Purpose |
|---|---|
| `docker-compose.yml` | Recyclarr v9 server, joined to the network your Sonarr and Radarr already use |
| `config/recyclarr.yml` | One Sonarr instance (`WEB-1080p`) and one Radarr instance (`Remux + WEB 1080p`), with one score override |
| `config/settings.yml` | Sync schedule (04:00) and log format for the server |
| `.env.example` | URLs and API keys, plus the key for Recyclarr's own server |

The config uses guide-backed quality profiles: one `trash_id` per profile pulls the qualities, custom formats, and scores from the TRaSH Guides. The config ships with deletion and score resets off, no renaming, and no score overrides. The article shows how to turn each on.

## Prerequisites

- Docker and Docker Compose v2
- A running Sonarr and Radarr, reachable from Docker by name on a shared network (the compose file expects an external network called `media`)
- The API key from each app (Settings, General, Security)
- Tested with Recyclarr v9.4.0 against fresh linuxserver Sonarr and Radarr containers (1 January 2027): preview and sync ran, and the server started with the 04:00 schedule

## How to Run

1. Copy the files and set your values:

   ```bash
   git clone https://github.com/KingPin/sumguy-examples.git
   cd sumguy-examples/self-hosting/recyclarr-trash-guides-sonarr-radarr
   cp .env.example .env
   ```

2. Edit `.env` with your URLs and API keys, and set `RECYCLARR_API_KEY` to the output of `openssl rand -hex 32`. Make sure user `1000` can write to `./config`, or change `user:`. Edit `docker-compose.yml` if your shared network is not named `media`.

3. Preview first. This reads from Sonarr and Radarr but changes nothing:

   ```bash
   docker compose run --rm recyclarr recyclarr sync --preview
   ```

4. Read the preview. Then take a backup in both Sonarr and Radarr (System, Backup). The sync overwrites custom formats that share a name with ones in your config, and restoring the backup is the only undo. Now run the real sync:

   ```bash
   docker compose run --rm recyclarr recyclarr sync
   ```

5. Start the server. It syncs at 04:00 daily (`config/settings.yml`):

   ```bash
   docker compose up -d
   ```

## Things to Know

- **`delete_old_custom_formats`** is `false` here. Set to `true`, it deletes custom formats that Recyclarr created earlier and that you later remove from the config. It never touches custom formats you made by hand.
- **`reset_unmatched_scores`** is off here. When enabled, it sets the score to `0` for every custom format in that profile that Recyclarr does not manage. Custom formats you scored manually get zeroed unless you list them under `except`.
- **`media_naming`** is not set, so your naming stays as it is. Adding it with `rename: true` turns on file renaming.
- **Pin the major version.** The image tag is `:9`. Recyclarr publishes no `latest` tag. v9 no longer reads `CRON_SCHEDULE`.
- The first sync creates the custom formats and the profiles. The next syncs only apply differences.

## Finding Other Profiles and Custom Formats

While the server runs, replace `run --rm` with `exec`.

```bash
docker compose run --rm recyclarr recyclarr list quality-profiles sonarr
docker compose run --rm recyclarr recyclarr list custom-format-groups radarr
docker compose run --rm recyclarr recyclarr list custom-formats radarr
docker compose run --rm recyclarr recyclarr list naming radarr
```

## Related

- Blog post: https://sumguy.com/recyclarr-trash-guides-sonarr-radarr/
- Recyclarr docs: https://recyclarr.dev
- TRaSH Guides: https://trash-guides.info
