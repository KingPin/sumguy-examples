# Postgres Row-Level Security for Multi-Tenant Apps

Companion kit for [Postgres RLS for Multi-Tenant Apps](https://sumguy.com/postgres-rls-multi-tenant/).

One shared schema, a `tenant_id` column on every tenant-owned table, and RLS policies
that read the current tenant from a transaction-scoped setting (`app.tenant_id`).
`test.sh` runs 14 demos that show the policies working and the places they leak.

## What's here

| File | Purpose |
|------|---------|
| `compose.yaml` | Postgres 19 with the init script mounted. No host port is published. |
| `init/01-schema.sql` | Roles, tables, seed data for two tenants, policies, and two views. |
| `test.sh` | Runs every demo through `docker compose exec` as the right role. |
| `app_example.py` | psycopg 3 example: one transaction per request, `set_config(..., true)`. |
| `results.txt` | Output of `test.sh` from the tested run. |

## Roles

| Role | Login | Notes |
|------|-------|-------|
| `app_owner` | no | Owns the tables. `FORCE ROW LEVEL SECURITY` makes the policies apply to it. |
| `app_user` | yes | What the application connects as. Not an owner, no `BYPASSRLS`. |
| `app_admin` | yes | Has `BYPASSRLS`. For support tooling and full backups. |
| `postgres` | yes | Superuser from the image. Skips every policy. |

## Tested with

- PostgreSQL 19.0 (`postgres:19.0` image)
- Docker Engine 29.10, Docker Compose v2
- Python 3.13, psycopg 3.3.10 (for `app_example.py` only)

## Run it

```bash
docker compose up -d --wait
./test.sh
```

Compare your output with `results.txt`.

Python example (runs in a throwaway container on the compose network):

```bash
docker run --rm --network postgres-rls-multi-tenant_default \
  -v "$PWD/app_example.py:/app_example.py:ro" python:3.13-slim \
  sh -c "pip install -q 'psycopg[binary]' && python /app_example.py"
```

The network name comes from the directory name. If you cloned the kit into a
directory with another name, check `docker network ls`.

Clean up:

```bash
docker compose down -v
```

## Notes

- The passwords in `init/01-schema.sql` and `compose.yaml` are demo values. Change them
  before you copy any of this into a real deployment.
- Inside the container, local socket connections use `trust` auth (the image default),
  so `test.sh` does not need passwords. `app_example.py` connects over TCP with a password.
