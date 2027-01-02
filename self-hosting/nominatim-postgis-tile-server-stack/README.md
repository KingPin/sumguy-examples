# Full Self-Hosted Maps Stack: Nominatim + PostGIS + Martin

End-to-end self-hosted maps: address geocoding via [Nominatim](https://nominatim.org/), spatial queries via [PostGIS](https://postgis.net/), and vector tile serving via [Martin](https://github.com/maplibre/martin). All behind a single [Caddy](https://caddyserver.com/) reverse proxy.

Companion to the article: [Full Self-Hosted Maps Stack](https://sumguy.com/nominatim-postgis-tile-server-stack/) on SumGuy's Ramblings.

## What it does

- Runs PostgreSQL + PostGIS for the tile tables (`osm` schema) and your spatial queries
- Runs Nominatim as a separate service for address geocoding
- Runs Martin to serve PostGIS tables as vector tiles
- Puts Caddy in front so each service has its own hostname (`geocode.lan`, `tiles.lan`)

## Prerequisites

- Docker and Docker Compose
- A box with at least 32 GB RAM and 1 TB NVMe (continental scale)
- Tested versions: `postgis/postgis:17-3.5`, `mediagis/nominatim:5.3`, `ghcr.io/maplibre/martin:2.1.0`, `caddy:2`
- A separate `osm2pgsql` step (not in this Compose file) to populate the `osm` schema with tile-friendly tables

## How to run it

### 1. Set passwords

```bash
cp .env.example .env
# edit .env — set both POSTGRES_PASSWORD and NOMINATIM_PASSWORD
```

### 2. Download the extract

Both imports read this one file.

```bash
mkdir -p data
curl -L -o data/north-america-latest.osm.pbf \
  https://download.geofabrik.de/north-america-latest.osm.pbf
```

### 3. Start the stack and create the tile schema

```bash
docker compose up -d
docker exec postgres psql -U postgres -d maps -c "CREATE SCHEMA osm;"
docker compose logs -f nominatim
```

The Nominatim import will take 12 to 18 hours for North America.

### 4. Import OSM data into the osm schema for tile serving

The included `style.lua` is a minimal osm2pgsql flex style that produces the `osm.roads`, `osm.water`, and `osm.buildings` tables that `martin-config.yaml` publishes (geometries in EPSG:3857).

```bash
cp style.lua data/style.lua
set -a; . ./.env; set +a

docker run --rm \
  -v "$(pwd)/data:/data" \
  -e PGPASSWORD="$POSTGRES_PASSWORD" \
  --network=host \
  iboates/osm2pgsql:latest \
  osm2pgsql \
    --create \
    --output=flex \
    --style=/data/style.lua \
    --slim \
    --cache=8000 \
    --number-processes=8 \
    -H localhost -d maps -U postgres \
    /data/north-america-latest.osm.pbf

docker compose restart martin
```

For a more complete import, osm2pgsql's [`generic.lua`](https://github.com/osm2pgsql-dev/osm2pgsql/blob/master/flex-config/generic.lua) is the canonical base. It has a **different shape**: it splits by geometry type into tables in the `public` schema with all tags in a `tags jsonb` column, so you have to change `martin-config.yaml` to match. OpenMapTiles is not a drop-in here, because it imports via imposm3 and YAML mappings.

### 5. Smoke test

```bash
# Geocoding
curl "http://localhost:8080/search?q=1600+Pennsylvania+Ave+Washington&format=json"

# Tiles catalog
curl "http://localhost:3000/catalog"

# Spatial query against PostGIS
docker exec -it postgres psql -U postgres -d maps -c "SELECT count(*) FROM osm.roads;"
```

### 6. Front-end usage

Point a MapLibre or Leaflet client at `https://tiles.lan/{layer}/{z}/{x}/{y}` for tiles, and `https://geocode.lan/search?q=...` for geocoding. See the article for a minimal MapLibre HTML example.

## Files

- `docker-compose.yml` — full stack (Postgres, Nominatim, Martin, Caddy)
- `.env.example` — passwords; copy to `.env`
- `martin-config.yaml` — Martin config publishing the `water`, `roads`, and `buildings` layers
- `style.lua` — minimal osm2pgsql flex style; produces `osm.roads`, `osm.water`, `osm.buildings`
- `Caddyfile` — reverse proxy with two hostnames

## Notes

- Nominatim's `mediagis` image runs its own internal Postgres for Nominatim data. The `postgis/postgis` instance is for the tile schema and your spatial queries.
- `shm_size: 1gb` on Postgres and Nominatim is not optional.
- Martin and Nominatim send CORS headers that allow any origin. Do not expose the stack to the internet without rate limits.
- `tls internal` uses Caddy's own CA. Trust it with `docker cp caddy:/data/caddy/pki/authorities/local/root.crt .`.
- The Nominatim import alone takes 6–18 hours. The osm2pgsql import for tiles takes another 4–6 hours.

## Reading

- [Martin docs](https://maplibre.org/martin/)
- [Nominatim docs](https://nominatim.org/release-docs/latest/)
- [PostGIS docs](https://postgis.net/documentation/)
- [SumGuy's Ramblings — Nominatim install](https://sumguy.com/nominatim-self-hosted-geocoding-server/)
- [SumGuy's Ramblings — PostGIS for self-hosted mapping](https://sumguy.com/postgis-self-hosted-mapping/)
