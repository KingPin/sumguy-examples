# NetBox for a home lab, driven by pynetbox

Companion files for https://sumguy.com/netbox-home-lab/

Runs [NetBox](https://github.com/netbox-community/netbox) with the official
[netbox-docker](https://github.com/netbox-community/netbox-docker) stack, then
fills it from Python instead of clicking through forms. The scripts seed a small
lab (one site, a server VLAN and prefix, three devices with primary IPs),
reserve the next free IP, and print an Ansible inventory from what NetBox knows.

## Files

| File | What it does |
| --- | --- |
| `docker-compose.override.yml` | Drop-in for a netbox-docker checkout. Binds the UI to `127.0.0.1:8000` and creates an `admin` superuser on first start. |
| `seed_lab.py` | Creates the site, roles, device types, VLAN 10, `192.168.10.0/24`, the gateway IP, and three devices with `eth0` and a primary IPv4. Every object is get-or-create, so re-running it changes nothing. |
| `next_ip.py` | Reserves the next free address in a prefix: `./next_ip.py 192.168.10.0/24 "new-vm"`. |
| `inventory.py` | Prints an Ansible INI inventory, one group per device role, `ansible_host` set from the primary IP. |
| `requirements.txt` | `pynetbox==7.9.0`. |

## Prerequisites and tested versions

- Docker with the Compose plugin (tested on Docker 29.10, Compose 5.8, linux/amd64)
- Python 3.12 or newer on the host for the scripts (pynetbox 7.9.0 requires it; tested on 3.14)
- Tested on 2026-12-16 with netbox-docker `5.1.2` (image `netboxcommunity/netbox:v4.7-5.1.2`, NetBox 4.7.7), `postgres:18-alpine`, `valkey/valkey:9.1-alpine`, pynetbox 7.9.0
- About 1.3 GB of RAM idle, just after boot (NetBox ~1.0 GB, worker ~190 MB, the rest small). One-off probe on one machine.

## How to run

1. Get the stack and drop in the override:

   ```bash
   git clone -b release https://github.com/netbox-community/netbox-docker.git
   cd netbox-docker
   cp /path/to/this/folder/docker-compose.override.yml .
   ```

2. Replace the sample secrets. `env/netbox.env` ships with a public `SECRET_KEY`,
   `API_TOKEN_PEPPER_1`, and database and Redis passwords. Generate two 50-character
   values for the key and the pepper:

   ```bash
   docker compose run --rm --no-deps netbox /opt/netbox/netbox/generate_secret_key.py
   ```

   Run it twice. Paste one value into `SECRET_KEY` and the other into
   `API_TOKEN_PEPPER_1` in `env/netbox.env`, inside single quotes like the
   samples. The keys contain `$` and `#`; the single quotes keep Compose from
   reading them as variables or comments.

   Then change three passwords, each in two files, to matching new values:

   | Password | `env/netbox.env` | Other file |
   | --- | --- | --- |
   | Database | `DB_PASSWORD` | `POSTGRES_PASSWORD` in `env/postgres.env` |
   | Redis (tasks) | `REDIS_PASSWORD` | `REDIS_PASSWORD` in `env/redis.env` |
   | Redis (cache) | `REDIS_CACHE_PASSWORD` | `REDIS_PASSWORD` in `env/redis-cache.env` |

   Change `SUPERUSER_PASSWORD` in the override. Do all of this before the first
   `up`: Postgres only reads `POSTGRES_PASSWORD` when it creates an empty volume.

3. Start it. The first start runs every database migration and can outlast the
   90 s healthcheck window, so `up` can report the container as unhealthy.
   Wait and run `up` again; the worker starts once NetBox is healthy.

   ```bash
   docker compose pull
   docker compose up -d
   # if it reports "unhealthy" on the first boot:
   docker compose ps          # wait for netbox to show (healthy)
   docker compose up -d
   ```

4. Get a v2 API token (or create one in the UI under your user menu):

   ```bash
   curl -s -X POST http://127.0.0.1:8000/api/users/tokens/provision/ \
     -H 'Content-Type: application/json' \
     -d '{"username":"admin","password":"YOUR-PASSWORD"}'
   ```

   The token string is `nbt_<key>.<token>` from the JSON reply.

5. Run the scripts:

   ```bash
   python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
   export NETBOX_URL=http://127.0.0.1:8000
   export NETBOX_TOKEN='nbt_xxxxxxxxxxxx.yyyyyyyy...'
   .venv/bin/python seed_lab.py
   .venv/bin/python next_ip.py 192.168.10.0/24 "new-vm"   # prints 192.168.10.3/24
   .venv/bin/python inventory.py > hosts.ini
   ```

## Notes

- `seed_lab.py` records `192.168.10.1/24` as the gateway on purpose. Without
  that record, `available_ips` returns `.1` as the first free address.
- For a live Ansible inventory instead of a generated file, the
  `netbox.netbox` collection ships the `netbox.netbox.nb_inventory` plugin.
- Throw it all away with `docker compose down -v`.
