# authentik-traefik

Full Authentik identity provider behind Traefik. PostgreSQL + server + worker (Redis was removed in authentik 2025.10). The minimum viable IdP for native OIDC against apps like Gitea, Grafana, Nextcloud, Portainer.

## What this proves

- Authentik web UI reachable at `https://authentik.home.internal/if/admin/`
- Healthchecks gating server/worker startup so they don't race the DB
- Postgres pinned to v16, image versions pinned so server and worker stay in lockstep
- Traefik labels for HTTPS routing

## Setup

```bash
# 1. Shared proxy network, then Traefik from the sibling stack
docker network create proxy   # skip if it exists
(cd ../authelia-traefik && docker compose up -d traefik)

# authentik runs as UID 1000
mkdir -p data custom-templates && sudo chown -R 1000:1000 data

# 2. Generate secrets and fill .env
cp .env.example .env
sed -i "s|replace-me-with-a-long-random-password|$(openssl rand -hex 24)|" .env
sed -i "s|replace-me-with-a-long-random-secret|$(openssl rand -base64 60 | tr -d '\n')|" .env

# 3. Hosts entry (or real DNS)
echo "127.0.0.1 authentik.home.internal" | sudo tee -a /etc/hosts

# 4. Launch
docker compose up -d

# 5. Bootstrap admin
# Open https://authentik.home.internal/if/flow/initial-setup/ in your browser
# and follow the prompts to create the first admin user.
```

## Wiring up Gitea via OIDC

In Authentik:

1. **Applications → Providers → Create → OAuth2/OpenID Provider**
   - Name: `gitea`
   - Authorization flow: `default-provider-authorization-explicit-consent`
   - Redirect URIs: `https://git.home.internal/user/oauth2/authentik/callback`
   - Save the Client ID and Client Secret.
2. **Applications → Applications → Create**
   - Name: `Gitea`
   - Slug: `gitea`
   - Provider: the one you just created.
3. In Gitea: **Site Administration → Authentication Sources → Add Source**
   - Name: `authentik` (the redirect URI above uses this name)
   - Type: OAuth2
   - OAuth2 Provider: OpenID Connect
   - Client ID / Secret: from Authentik
   - OpenID Connect Auto Discovery URL: `https://authentik.home.internal/application/o/gitea/.well-known/openid-configuration`

Gitea fetches the discovery URL itself, so it has to resolve the name and trust the certificate. It won't trust Traefik's self-signed one. Use a real domain with a trusted certificate, and change the router rule and the URL to match.

Users hitting Gitea now see "Sign in with Authentik."

## Wiring up forward auth for non-OIDC apps

These steps use `app.home.internal` as the protected app. Swap in your own name, and point it at the host in DNS or `/etc/hosts`.

1. In Authentik, create a **Proxy Provider** in "forward auth (single application)" mode with **External host** set to `https://app.home.internal`, then an **Application** that uses it.
2. Edit the **authentik Embedded Outpost** and add that application. The server container serves the outpost, so there is nothing else to deploy.
3. Add these labels to the `server` service in `docker-compose.yml`, then run `docker compose up -d`. The router sends `/outpost.goauthentik.io/` on the app's domain to the outpost. The middleware asks the outpost about each request.

   ```yaml
   - "traefik.http.routers.app-outpost.rule=Host(`app.home.internal`) && PathPrefix(`/outpost.goauthentik.io/`)"
   - "traefik.http.routers.app-outpost.entrypoints=websecure"
   - "traefik.http.routers.app-outpost.tls=true"
   - "traefik.http.routers.app-outpost.service=authentik"
   - "traefik.http.middlewares.authentik.forwardauth.address=http://server:9000/outpost.goauthentik.io/auth/traefik"
   - "traefik.http.middlewares.authentik.forwardauth.trustForwardHeader=true"
   - "traefik.http.middlewares.authentik.forwardauth.authResponseHeaders=X-authentik-username,X-authentik-groups,X-authentik-email,X-authentik-name,X-authentik-uid"
   ```

4. Add this label to the app you want to protect, which also needs to be on the `proxy` network:

   ```yaml
   - "traefik.http.routers.app.middlewares=authentik@docker"
   ```

The forward auth steps follow authentik's Traefik docs and were not run here.

## What to read next

- [Article: Authentik vs Authelia](https://sumguy.com/authentik-vs-authelia/)
- [Article: Caddy vs Traefik](https://sumguy.com/caddy-vs-traefik/) — proxy choice in front of Authentik
- [Article: WebAuthn / Passkeys for Sysadmins](https://sumguy.com/webauthn-passkeys-sysadmins/) — strong 2FA for your users

## Tested versions

- Authentik 2026.11.1 (compose file checked with `docker compose config` on 2027-01-01)
- Postgres 16-alpine
- Traefik 3.8

Upgrading from the older 2024.10 version of this stack: back up first and move one release at a time.

## Backup

Authentik's state lives in `./database/` (Postgres), `./data/` and `.env`. Back up both:

```bash
# Postgres dump
docker exec authentik-db pg_dump -U authentik authentik > authentik-db-$(date +%F).sql

# Uploads, templates and secrets
sudo tar -czf authentik-data-$(date +%F).tar.gz ./data ./custom-templates .env
```

Losing the database means re-enrolling every user's TOTP and WebAuthn keys. Don't skip this.
