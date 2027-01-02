# Garage + Nextcloud (MinIO Replacement)

A working Docker Compose stack that runs Nextcloud with all file data living in [Garage](https://garagehq.deuxfleurs.fr/) — an S3-compatible object store designed for small self-hosted deployments. This is the recommended replacement after MinIO archived its open-source community edition on April 25, 2026.

📖 **Full article:** [MinIO Is Archived: Move to Garage](https://sumguy.com/minio-archived-garage-alternative/)

## What This Is

A four-service Compose stack:

- **garage** — single-node Garage instance, S3 API on `:3900`, admin API on `:3903`
- **nextcloud** — Apache image, talks to Garage as its primary object store
- **db** — Postgres 16 for Nextcloud's metadata
- **redis** — file locking / cache for Nextcloud

It uses Garage's new (April 2026) `--single-node` mode together with `--default-access-key`, `--default-secret-key`, and `--default-bucket` so the cluster, access key, and bucket are all autocreated on first boot. No `garage layout assign`, no `mc admin user add`, no separate init container.

## Prerequisites

- Docker and Docker Compose v2
- ~2 GB free RAM
- Ports `8080`, `3900` and `3903` available on the host
- Nextcloud upgrades one major version at a time. If you started this stack on 30, step through 31, 32, 33 and then 34.

## Files

| File | Purpose |
|---|---|
| `docker-compose.yml` | Garage + Nextcloud + Postgres + Redis |
| `garage.toml` | Garage server config (mounted read-only into the container) |
| `.env.example` | Template for secrets and credentials |

## How to Run

1. Create `.env` with generated secrets. Run this once, on a fresh install:

   ```bash
   cp .env.example .env
   sed -i \
     -e "s|^GARAGE_RPC_SECRET=.*|GARAGE_RPC_SECRET=$(openssl rand -hex 32)|" \
     -e "s|^GARAGE_ADMIN_TOKEN=.*|GARAGE_ADMIN_TOKEN=$(openssl rand -hex 32)|" \
     -e "s|^GARAGE_METRICS_TOKEN=.*|GARAGE_METRICS_TOKEN=$(openssl rand -hex 32)|" \
     -e "s|^GARAGE_DEFAULT_ACCESS_KEY=.*|GARAGE_DEFAULT_ACCESS_KEY=GK$(openssl rand -hex 16)|" \
     -e "s|^GARAGE_DEFAULT_SECRET_KEY=.*|GARAGE_DEFAULT_SECRET_KEY=$(openssl rand -hex 32)|" \
     -e "s|^NEXTCLOUD_ADMIN_PASSWORD=.*|NEXTCLOUD_ADMIN_PASSWORD=$(openssl rand -hex 16)|" \
     -e "s|^POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=$(openssl rand -hex 16)|" \
     .env
   chmod 600 .env
   ```

2. Bring it up:

   ```bash
   docker compose up -d
   ```

3. Watch Garage finish initialising — first boot creates the layout, the access key, and the bucket:

   ```bash
   docker compose logs -f garage
   ```

4. Browse to `http://localhost:8080` and log in with `NEXTCLOUD_ADMIN_USER` and `NEXTCLOUD_ADMIN_PASSWORD` from `.env`. The S3 backend is already wired through the `OBJECTSTORE_S3_*` environment variables — Nextcloud will store every uploaded file in the Garage `nextcloud` bucket from day one.

5. Verify Garage is serving traffic:

   ```bash
   curl -I http://localhost:3900
   ```

   You should see an HTTP response from the Garage S3 endpoint (a 403 is fine, it just means you didn't sign the request).

## Tear Down

```bash
docker compose down -v
```

The `-v` removes the named volumes — that includes Garage's data and metadata, Postgres, and Nextcloud's web root. Drop it if you want to keep state.

## Troubleshooting

- **Garage exits immediately with a panic about `rpc_secret`.** The `GARAGE_RPC_SECRET` must be exactly 64 hex characters (32 bytes). Re-run `openssl rand -hex 32` and update `.env`.
- **Nextcloud setup screen complains about S3.** Confirm the `garage` container is healthy (`docker compose ps`), and that the `OBJECTSTORE_S3_BUCKET` value matches `GARAGE_DEFAULT_BUCKET`.
- **S3 versioning quirks.** Garage does not support S3 object versioning. See [issue #166](https://git.deuxfleurs.fr/Deuxfleurs/garage/issues/166). Nextcloud doesn't depend on it, but other tooling might.
- **Migrating from an existing MinIO deploy.** Use `mc mirror minio-old/yourbucket garage/nextcloud` (or `rclone sync`) to copy objects across before flipping Nextcloud's config.

## License

The Compose files in this directory are released under the same license as the [sumguy-examples](https://github.com/KingPin/sumguy-examples) repo. Garage itself is AGPL-3.0; Nextcloud is AGPL-3.0; Postgres and Redis use their own licenses.
