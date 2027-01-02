# LANCache for a home lab with Pi-hole or AdGuard Home

Companion files for [LANCache: Cache Steam Downloads at Home](https://sumguy.com/lancache-steam-download-cache/).

A single `lancachenet/monolithic` container caches Steam (and Epic, Battle.net, and others) on your LAN. The second PC, the Steam Deck, and the reinstall next month pull the game from your disk instead of the internet. DNS overrides come from the resolver you already run. LANCache's own DNS container is included as an optional profile.

## Files

| File | What it does |
|------|--------------|
| `docker-compose.yml` | `monolithic` cache, plus `lancache-dns` behind the `dns` profile |
| `.env.example` | Cache IP, cache size, index memory. Copy to `.env` |
| `dns-overrides/config.json` | Input for the `uklans/cache-domains` generator scripts (Steam, Epic, Blizzard) |
| `check-cache.sh` | Heartbeat, DNS override, and MISS-then-HIT smoke test |

## Prerequisites

- Linux host with Docker Engine and the Compose plugin. The images are published for amd64 only.
- A private (RFC 1918) IP for the cache that nothing else uses on ports 80 and 443. A second IP on the host works, as long as any other web server on the host binds only its own IP (a `0.0.0.0:80` listener still collides).
- Disk space for the cache. Put `CACHE_ROOT` on the disk you want to fill.
- `git` and `jq` for the `cache-domains` generator scripts.
- `dig` and `curl` on the machine that runs `check-cache.sh`.

Tested 2026-12-17 with `lancachenet/monolithic:latest` (Ubuntu 26.04, nginx 1.28.3) and `lancachenet/lancache-dns:latest`, Docker Engine 29.10.1.

## Run it

1. Copy and edit the env file:

   ```bash
   cp .env.example .env
   # set LANCACHE_IP, CACHE_ROOT, CACHE_DISK_SIZE, CACHE_INDEX_SIZE
   ```

2. Start the cache:

   ```bash
   docker compose up -d
   ```

3. Point DNS at it. Pick one.

   **Pi-hole v6 or AdGuard Home (recommended):**

   ```bash
   git clone --depth 1 https://github.com/uklans/cache-domains.git
   cp dns-overrides/config.json cache-domains/scripts/config.json   # edit the IP first
   cd cache-domains/scripts
   bash create-dnsmasq.sh       # Pi-hole: output/dnsmasq/lancache.conf
   bash create-adguardhome.sh   # AdGuard Home: output/adguardhome/lancache.conf
   ```

   Pi-hole v6 ignores `/etc/dnsmasq.d/` until you enable it:
   `pihole-FTL --config misc.etc_dnsmasq_d true` (or `FTLCONF_misc_etc_dnsmasq_d: "true"` in Docker).
   Copy `lancache.conf` into `/etc/dnsmasq.d/` and restart FTL. In Docker, mount a host directory at `/etc/dnsmasq.d`, put the file there, and recreate the container with `docker compose up -d` (`restart` doesn't apply compose file changes).

   AdGuard Home: copy the file to the `userfilters/` directory under its work dir, then add it under Filters, DNS blocklists, Add blocklist, Add a custom list.

   **LANCache's own DNS:**

   ```bash
   docker compose --profile dns up -d
   ```

   Then hand out `DNS_BIND_IP` as the DNS server via DHCP.

4. Verify:

   ```bash
   ./check-cache.sh 192.168.1.50            # uses your default resolver
   ./check-cache.sh 192.168.1.50 192.168.1.2  # ask a specific DNS server
   ```

   Expected: `204`, the cache IP for `lancache.steamcontent.com`, then `MISS` followed by `HIT`.

## Notes

- `lancache-dns` exits on start if `LANCACHE_IP` is set without `USE_GENERIC_CACHE=true`, or if the IP is not private.
- `CACHE_INDEX_SIZE`: upstream recommends 250m per 1 TB of `CACHE_DISK_SIZE`.
- Cache files are owned by uid 33 (`www-data` inside the container).
- HTTPS is passed through on 443, not cached.
- Warm the cache ahead of time with [steam-lancache-prefill](https://github.com/tpill90/steam-lancache-prefill).
