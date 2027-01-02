#!/usr/bin/env bash
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

cd "$tmp"
git init -q
git config user.name "Leak Test"
git config user.email "leak-test@example.com"
cp "$here/.pre-commit-config.yaml" "$here/.gitleaks.toml" .
pre-commit install

# Fake token: right shape, not a real credential.
echo 'RENOVATE_GITHUB_COM_TOKEN=ghp_aB3dE5gH7jK9mN1pQ3sT5vW7yZ9bC1dE3fG5' > config.env
git add config.env

if out="$(git commit -m "add config" 2>&1)"; then
  echo "$out"
  echo "FAIL: the commit went through, no hook caught the fake token"
  exit 1
fi

echo "$out"
# A commit can also fail because a hook did not build. Require the gitleaks finding.
if grep -q "github-pat" <<<"$out"; then
  echo "OK: gitleaks blocked the commit"
else
  echo "FAIL: the commit failed, but gitleaks did not report the token"
  exit 1
fi
