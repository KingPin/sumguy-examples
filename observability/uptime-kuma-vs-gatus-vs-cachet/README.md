# Uptime Kuma vs Gatus vs Cachet

Companion files for the post [Uptime Kuma vs Gatus vs Cachet](https://sumguy.com/uptime-kuma-vs-gatus-vs-cachet/).

Three self-hosted status page options, each in its own folder:

| Folder | What it is |
|---|---|
| `uptime-kuma/` | GUI-driven monitor with status pages (Compose only) |
| `gatus/` | YAML health checks, built-in dashboard, Cachet bridge via custom alert, external-endpoint push script |
| `cachet/` | Cachet 3.x built from source (no official image), plus a script that sets component status through the API |

## Prerequisites and tested versions

Tested 2026-10-14 with Docker 29.8 and Docker Compose.

- Uptime Kuma 2.5.6 (`louislam/uptime-kuma:2`)
- Gatus v5.37.0 (`ghcr.io/twin/gatus:v5.37.0`)
- Cachet `3.x` branch (reports `3.x-dev`, PHP 8.4). Install steps and API calls rechecked 2027-01-02 in a `php:8.4-cli` container; `docker compose build` was not rerun. Cachet has no tagged 3.x release and no maintained official Docker image, so the build clones a moving branch. Treat it as pre-release. The last tagged release is v2.4.1 (2023-11-07).

## Run

Uptime Kuma:

```bash
cd uptime-kuma && docker compose up -d   # http://localhost:3001
```

Cachet:

```bash
cd cachet
cp .env.example .env                      # set APP_KEY: echo "base64:$(openssl rand -base64 32)"
docker compose up -d --build              # http://localhost:8000
docker compose exec cachet php artisan cachet:make:user admin@example.com \
  --password='pick-a-real-one' --admin=1 --name=admin
docker compose exec cachet php artisan tinker \
  --execute='echo App\Models\User::first()->createToken("gatus")->plainTextToken;'
```

Create a component named Blog (id 1) in the dashboard, or with `POST /api/components`. Cachet writes need a bearer token.

Gatus (the second Compose file joins the Cachet network so `cachet:8000` resolves; drop it to run Gatus alone):

```bash
cd gatus
touch .env && chmod 600 .env             # Compose reads this file on every up
echo 'CACHET_TOKEN=<token from above>' >> .env
echo "PUSH_TOKEN=$(openssl rand -hex 32)" >> .env
docker compose -f docker-compose.yml -f docker-compose.cachet.yml up -d   # http://localhost:8080
```

`config.yaml` points at `https://example.com/`. Change it to your own service. If your Cachet folder has another name, change the network name in `docker-compose.cachet.yml`.

Push a job result to Gatus: `PUSH_TOKEN=... ./push-backup-status.sh true`. Use the `PUSH_TOKEN` value from `gatus/.env`, and put the same value in your backup script.

Set a Cachet status by hand: `CACHET_TOKEN=... ./set-component-status.sh 1 4`.

Cachet component status values: 1 operational, 2 performance issues, 3 partial outage, 4 major outage, 5 unknown, 6 under maintenance.

## Notes

- Gatus defaults to in-memory storage. This config uses SQLite on a volume so history survives restarts.
- The Cachet container runs `php artisan serve`, a development server. Keep it on your LAN or behind a reverse proxy.
