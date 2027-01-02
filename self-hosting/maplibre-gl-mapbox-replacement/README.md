# maplibre-gl-mapbox-replacement

Drop-in replacement for Mapbox GL JS v1 — no token, no license fees, no phone-home. MapLibre GL JS is the community fork that kept the BSD-3-Clause code alive after Mapbox moved to its proprietary Terms of Service in 2020.

## Prerequisites

- A tile source (Tileserver-GL, PMTiles on R2/S3, or the hosted OpenFreeMap)
- The page pins `maplibre-gl@5.24.2`: 6.x has no plain-script build, and 5.x before 5.24.1 has a critical XSS bug
- A browser that supports WebGL (Chrome, Firefox, Safari 15+, Edge)
- No build step — pure CDN HTML

## Run it

Serve the folder with a static file server. Opening `index.html` from disk fails, because the page loads `/style.json`:

```bash
# Python one-liner
python3 -m http.server 3000

# npx serve
npx serve .

# caddy
caddy file-server --root . --listen :3000
```

Then open http://localhost:3000.

### Point at your tile server

Edit `style.json` — change the tile URL in the `sources.openmaptiles.tiles` array:

```json
"tiles": ["http://your-tileserver:8080/data/v3/{z}/{x}/{y}.pbf"]
```

Edit `index.html` — change `center` to your region and `style` if you rename the file.

### Verify your tile server is alive

```bash
curl "http://localhost:8080/data/v3/11/525/761.pbf" \
  -o /dev/null -w "%{http_code} %{size_download}b\n"
# 200 + non-zero bytes = working
# 204 = valid empty tile (ocean/forest areas)
# 404 = wrong tile source name or zoom range
```

## Notes

- `style.json` uses the same GL JSON spec as Mapbox. Styles exported from Maputnik work without modification.
- The `["interpolate", ["linear"], ["zoom"], ...]` expression syntax is identical between MapLibre and Mapbox.
- PMTiles alternative: load the pmtiles script after the MapLibre script tag, call `maplibregl.addProtocol('pmtiles', new pmtiles.Protocol().tile)`, and replace the source's `tiles` array with a `pmtiles://` `url`. Match `source-layer` names to your tiles.
- Mapbox v1 migration is usually a find-and-replace: `mapboxgl.` → `maplibregl.`, swap CDN URLs. Most third-party plugins work unchanged.
- Reduce symbol layers at low zoom levels on mobile — that's the main perf knob for mid-range Android devices.

[Read the article](https://sumguy.com/maplibre-gl-mapbox-replacement/)
