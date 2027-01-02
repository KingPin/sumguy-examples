# OpenBao vs Vault

Compose files and a KV copy script for comparing OpenBao and HashiCorp Vault. Companion to [OpenBao vs Vault After the License Change](https://sumguy.com/openbao-vs-vault/).

## What it does

- `docker-compose.dev.yml` runs OpenBao and Vault side by side in dev mode (in-memory, root token `dev-root`). OpenBao listens on host port 8200, Vault on 8201.
- `docker-compose.yml` plus `config/config.hcl` run a single-node OpenBao with Raft storage on a named volume.
- `copy-kv.sh` copies top-level keys from a Vault KV v2 mount at `secret/` into an OpenBao KV v2 mount at `secret/`, through the API. Nested folders are skipped and only the latest version of each secret is copied.

## Prerequisites

Tested 2026-12-05 with:

- Docker with the Compose plugin
- `openbao/openbao:2.7.3` and `hashicorp/vault:2.2.2`. The pins have since moved to 2.7.4 and 2.2.3, smoke-tested 2027-01-01 (dev-mode `kv put` on both, Raft `operator init` on OpenBao)
- For `copy-kv.sh`: the `vault` and `bao` CLIs and `jq` on your `PATH`

## Run

Dev mode, both servers:

```bash
docker compose -f docker-compose.dev.yml up -d
docker compose -f docker-compose.dev.yml exec -e BAO_TOKEN=dev-root openbao \
  bao kv put -mount=secret app/db password=hunter2
docker compose -f docker-compose.dev.yml exec -e VAULT_TOKEN=dev-root vault \
  vault kv put -mount=secret app/db password=hunter2
docker compose -f docker-compose.dev.yml down
```

Single-node OpenBao with Raft:

```bash
docker compose up -d
docker compose exec openbao bao operator init -key-shares=1 -key-threshold=1
docker compose exec openbao bao operator unseal          # paste the unseal key
docker compose exec -e BAO_TOKEN=<root-token> openbao \
  bao secrets enable -path=secret kv-v2
```

You unseal again after every restart. Keep the unseal key and root token off this host. `tls_disable = true` is only acceptable on localhost or behind a reverse proxy that terminates TLS.

Copy KV secrets from Vault to OpenBao:

```bash
export VAULT_ADDR=https://vault.example.com:8200 VAULT_TOKEN=...
export BAO_ADDR=https://bao.example.com:8200 BAO_TOKEN=...
./copy-kv.sh
```
