# openrouteservice-all-in-one

Self-host OpenRouteService (ORS) for driving, cycling, and walking routing plus isochrones — all in one container. ORS is built on a fork of GraphHopper, handles its own graph build on first start, and exposes a clean REST API with a Swagger UI.

## Prerequisites

- Docker + Compose v2
- 16 GB RAM for the California example (JVM heap capped at 8 GB; tune `XMX` for your extract)
- A regional `.osm.pbf` extract — ORS builds the routing graph from it on first start
- Optional: `pip install openrouteservice` for the Python client example

## Run it

### 1. Download a regional extract

```bash
mkdir -p ors-data/files
curl -L https://download.geofabrik.de/north-america/us/california-latest.osm.pbf \
  -o ors-data/files/region.osm.pbf
```

Replace the URL with any Geofabrik extract that covers your area.

### 2. Start ORS

```bash
docker compose up -d
docker compose logs -f ors
```

Graph building runs on first start — watch for `Graphs were built successfully` in the logs. This takes 5–30 minutes depending on extract size and hardware.

### 3. Explore the API

Swagger UI is available at http://localhost:8080/ors/swagger-ui/index.html once ORS is ready. The port is bound to `127.0.0.1` because a local instance has no login.

### 4. Test with curl

```bash
# Driving route across San Francisco (lon,lat order; default cap is 100 km per route)
curl -s "http://localhost:8080/ors/v2/directions/driving-car?start=-122.4194,37.7749&end=-122.4089,37.7853" \
  | python3 -m json.tool | grep -E '"distance"|"duration"'

# Cycling route
curl -s "http://localhost:8080/ors/v2/directions/cycling-regular?start=-122.4194,37.7749&end=-122.3988,37.7651" \
  | python3 -m json.tool

# 15-minute walking isochrone around downtown SF
curl -s -X POST "http://localhost:8080/ors/v2/isochrones/foot-walking" \
  -H "Content-Type: application/json" \
  -d '{"locations":[[-122.4194,37.7749]],"range":[900]}'
```

### 5. Python client

```bash
pip install openrouteservice
python3 ors_client.py
```

## Notes

- `XMS` and `XMX` set the Java heap. ORS's rule of thumb is PBF size × profiles × 2.
- Profiles enabled: `driving-car`, `cycling-regular`, `foot-walking`. Add more in the environment block (`driving-hgv`, `cycling-road`, `foot-hiking`, `wheelchair`).
- `ors.engine.profile_default.build.source_file` must match the `.pbf` filename inside `ors-data/files/`. If you rename the PBF, update this env var and restart.
- Replacing the PBF doesn't rebuild the graphs. Set `REBUILD_GRAPHS: "true"` for one start, then remove it.
- ORS OpenAPI spec: http://localhost:8080/ors/v2/api-docs

[Read the article](https://sumguy.com/openrouteservice-all-in-one/)
