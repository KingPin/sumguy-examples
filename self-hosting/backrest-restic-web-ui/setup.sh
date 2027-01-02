#!/usr/bin/env bash
# Generates the two secrets the kit needs and a little sample data.
# Safe to re-run: it never overwrites an existing secret.
set -euo pipefail
cd "$(dirname "$0")"

mkdir -p secrets sample-data restore state
umask 077

if [[ ! -f secrets/repo-password ]]; then
  head -c 32 /dev/urandom | base64 | tr -d '\n' > secrets/repo-password
  echo "wrote secrets/repo-password (store a copy in your password manager)"
fi

if [[ ! -f secrets/admin-bcrypt ]]; then
  admin_pw="${BACKREST_ADMIN_PASSWORD:-$(head -c 18 /dev/urandom | base64 | tr -d '/+=\n')}"
  docker run --rm httpd:2.4-alpine htpasswd -nbB admin "$admin_pw" | cut -d: -f2 | tr -d '\n' > secrets/admin-bcrypt
  printf '%s' "$admin_pw" > secrets/admin-password
  echo "wrote secrets/admin-bcrypt (login: admin / $(cat secrets/admin-password))"
fi

if [[ -z "$(ls -A sample-data)" ]]; then
  echo "hello from $(date -u +%F)" > sample-data/hello.txt
  mkdir -p sample-data/docs
  seq 1 5000 > sample-data/docs/numbers.txt
fi
