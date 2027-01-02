# osmand-self-hosted-tiles-offline

Serve raster map tiles from your LAN with Tileserver-GL, then add the server to OsmAnd as an online map source. OsmAnd caches the tiles for offline use.

## Prerequisites

- Docker with Compose v2
- `wget` and `curl`
- OsmAnd on Android or iOS
- Your phone and server on the same LAN (or VPN)

## Run it

### 1. Build vector tiles

Run this in the folder that holds `docker-compose.yml`. Swap the Monaco URL for your region.

```bash
wget -O tiles/region.osm.pbf https://download.geofabrik.de/europe/monaco-latest.osm.pbf
docker run --rm -v "$PWD/tiles:/data" ghcr.io/systemed/tilemaker:master \
  /data/region.osm.pbf --output /data/region.mbtiles
```

The default config has no coastline data, so open sea isn't drawn as water.

### 2. Start Tileserver-GL

```bash
docker compose up -d
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8080/styles/basic-preview/0/0/0.png   # expect 200
```

Do not add a `config.json` to `tiles/`. Without one, Tileserver-GL creates the `basic-preview` style that renders PNG tiles.

### 3. Add the source in OsmAnd

1. Android only: Menu → Plugins → Online maps → ⋮ → Enable
2. Android: Menu → Configure map → Map source → Add manually. iOS: Menu → Configure map → Overlay / Underlay → Add online source
3. URL: `http://YOUR_LAN_IP:8080/styles/basic-preview/{0}/{1}/{2}.png`
4. Zoom 1 to 18, expire time blank, Pseudo-Mercator

## Notes

- `/data/...` URLs serve vector `.pbf` tiles, which OsmAnd cannot draw as a raster source.
- The server has no authentication. Do not forward port 8080 to the internet.

[Read the article](https://sumguy.com/osmand-self-hosted-tiles-offline/)
