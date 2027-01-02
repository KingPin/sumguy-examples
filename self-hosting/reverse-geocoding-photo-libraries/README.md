# reverse-geocoding-photo-libraries

Where PhotoPrism and Immich send your photo coordinates, plus a script that re-runs Immich's reverse geocoding.

- Immich geocodes on your own server from bundled GeoNames data. No configuration needed.
- PhotoPrism uses its hosted service. The Compose file shows the two related settings.

## Prerequisites

- Docker with Compose v2 (PhotoPrism)
- A running Immich server, plus `curl` and `jq` (backfill script)

## PhotoPrism

```bash
echo 'PHOTOPRISM_ADMIN_PASSWORD=change-me-please' > .env   # use your own
mkdir -p photos
docker compose up -d
docker compose exec photoprism photoprism index          # import photos
docker compose exec photoprism photoprism places update  # fill missing place names
```

Log in at `http://localhost:2342` as `admin`.

## Immich backfill

Create an API key under Account Settings, then:

```bash
IMMICH_HOST=http://localhost:2283 \
IMMICH_API_KEY=your-api-key-here \
bash scripts/backfill-geocoding.sh
```

It queues a metadata refresh for the assets owned by that user. Watch progress in the Immich admin panel under Jobs.

[Read the article](https://sumguy.com/reverse-geocoding-photo-libraries/)
