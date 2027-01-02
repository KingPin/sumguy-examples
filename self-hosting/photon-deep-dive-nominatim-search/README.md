# photon-deep-dive-nominatim-search

Run Photon (fuzzy/autocomplete search) and Nominatim (structured + reverse geocoding) side by side, unified behind a Caddy reverse proxy. Photon handles the "as-you-type" search box; Nominatim handles address lookup and reverse geocoding.

## Prerequisites

- Docker 27.x + Compose v2
- Disk: tens of GB for the New York Nominatim import, plus the Photon index (the North America dump is under 16 GB compressed and larger unpacked)
- RAM: 6 to 8 GB for Photon alone, more with Nominatim alongside
- Java 21+ on the host, for Path B only

## Run it

### 1. Start Nominatim

```bash
cp .env.example .env   # edit NOMINATIM_PASSWORD
docker compose up -d nominatim
docker compose logs -f nominatim
# Wait for "Nominatim is ready to accept requests"
```

### 2. Choose your Photon data

**Path A (prebuilt dump):** nothing to do. The Photon container downloads the `REGION` set in `docker-compose.yml` on first start. This path doesn't need Nominatim.

**Path B (your own Nominatim DB):** in `docker-compose.yml`, delete `REGION` and uncomment `INITIAL_DOWNLOAD=FALSE` and `UPDATE_STRATEGY=DISABLED`. Then, on the host:

```bash
curl -LO https://github.com/komoot/photon/releases/download/1.3.0/photon-1.3.0.jar
set -a; . ./.env; set +a
# "import" silently replaces any Photon database already in -data-dir
java -jar photon-1.3.0.jar import \
  -host localhost -port 5432 -database nominatim \
  -user nominatim -password "$NOMINATIM_PASSWORD" \
  -languages en,fr,de -data-dir ./photon-data
```

The image's Photon version has to match the jar.

### 3. Start Photon

```bash
docker compose up -d photon
docker compose logs -f photon
```

### 4. Test both APIs

```bash
# Photon: fuzzy search, returns GeoJSON FeatureCollection
# (the White House is only in the index if your data covers Washington, DC)
curl "http://localhost:2322/api?q=1600+Pensilvania+Ave&limit=5&lang=en"

# Photon — bias toward a location
curl "http://localhost:2322/api?q=pizza&lat=38.8977&lon=-77.0365&limit=5"

# Nominatim — structured search
curl "http://localhost:8080/search?q=1600+Pennsylvania+Ave&format=json&addressdetails=1&limit=5"

# Nominatim — reverse geocoding
curl "http://localhost:8080/reverse?lat=38.8977&lon=-77.0365&format=json"
```

### 5. Caddy proxy

```bash
docker compose up -d caddy
curl -H "Host: maps.lan" "http://localhost/photon/api?q=broadway"
```

Point `maps.lan` at this host in your DNS. The frontend calls `/photon/api?q=...` for autocomplete and `/nominatim/reverse?lat=...&lon=...` for everything else.

## Notes

- Photon does not support reverse geocoding well — use Nominatim's `/reverse` endpoint for that.
- The `lang` parameter on Photon returns localised place names if OSM has them (`?lang=de` for German).
- Prebuilt dumps exist for the planet, continents and selected countries at <https://download1.graphhopper.com/public/>.

[Read the article](https://sumguy.com/photon-deep-dive-nominatim-search/)
