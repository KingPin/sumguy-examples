# brouter-cycling-routing

Self-host BRouter for bike routing with a custom commute profile.

## Prerequisites

- Docker + Compose v2
- Disk for the 5°×5° segment tiles you ride in (the Chicago tile is about 80 MB)
- Tested with `ghcr.io/abrensch/brouter:v1.7.11`

## Run it

BRouter has no authentication and accepts profile uploads. Keep port 17777 on your LAN or VPN.

```bash
docker compose up -d
# Chicago tile. Pick yours at https://brouter.de/brouter/segments4/
docker exec brouter wget -P /segments4 https://brouter.de/brouter/segments4/W90_N40.rd5
curl "http://localhost:17777/brouter?lonlats=-87.65,41.85|-87.63,41.87&profile=commute&alternativeidx=0&format=geojson"
```

## The profile

`profiles/commute.brf` is mounted into `/profiles2` as a single file, next to the stock profiles and `lookups.dat`. Restart after you edit it:

```bash
docker compose restart brouter
```

[Read the article](https://sumguy.com/brouter-cycling-routing/)
