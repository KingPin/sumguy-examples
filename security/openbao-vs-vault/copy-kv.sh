#!/usr/bin/env bash
# Copies top-level KV v2 keys from Vault to OpenBao. Flat keyspace only.
set -euo pipefail
export VAULT_ADDR="${VAULT_ADDR:-https://vault.example.com:8200}"
export BAO_ADDR="${BAO_ADDR:-https://bao.example.com:8200}"
# VAULT_TOKEN and BAO_TOKEN come from your environment.

# Entries ending in / are folders; skip them or kv get fails and set -e stops the loop.
for key in $(vault kv list -mount=secret -format=json / | jq -r '.[] | select(endswith("/") | not)'); do
  vault kv get -mount=secret -format=json "$key" \
    | jq '.data.data' \
    | bao kv put -mount=secret "$key" -
done
