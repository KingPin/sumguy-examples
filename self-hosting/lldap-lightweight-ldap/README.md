# lldap-lightweight-ldap

A minimal LLDAP deployment: one container, one named volume, a user and group directory with a web UI that your self-hosted apps can bind to over LDAP. Includes the Authelia `authentication_backend` block that uses LLDAP as its user store.

Companion to the post: [LLDAP: Lightweight LDAP for Your Homelab](https://sumguy.com/lldap-lightweight-ldap/)

## Files

| File | What it is |
|---|---|
| `docker-compose.yml` | LLDAP v0.6.3, web UI and LDAP bound to loopback, shared `auth` network |
| `.env.example` | The three secrets LLDAP needs (copy to `.env`) |
| `authelia-ldap-backend.yml` | The `authentication_backend` section for Authelia's `configuration.yml` |

## Prerequisites

- Docker with Compose v2
- `ldapsearch` (package `ldap-utils` on Debian/Ubuntu, `openldap-clients` on Fedora/Alpine) for the checks

Tested 2026-11-29 with LLDAP `v0.6.3` on Docker 29.9 / Compose 5.8: the stack starts, `ldapsearch` binds as admin, and the backup below round-trips `users.db` and `lldap_config.toml`. The Authelia block was checked against the Authelia v4.39 docs, not run.

## Run it

1. Create the secrets:

   ```bash
   cat > .env <<EOF
   LLDAP_JWT_SECRET=$(openssl rand -base64 32)
   LLDAP_KEY_SEED=$(openssl rand -base64 32)
   LLDAP_LDAP_USER_PASS=$(openssl rand -base64 18)
   EOF
   chmod 600 .env
   ```

2. Edit `LLDAP_LDAP_BASE_DN` and `LLDAP_HTTP_URL` in `docker-compose.yml` if you do not want `dc=example,dc=com`.

3. Start it:

   ```bash
   docker compose up -d
   ```

4. Open `http://127.0.0.1:17170` (or put a reverse proxy in front) and log in as `admin` with `LLDAP_LDAP_USER_PASS`.

5. Check the directory answers:

   ```bash
   source .env
   ldapsearch -x -H ldap://127.0.0.1:3890 \
     -D "uid=admin,ou=people,dc=example,dc=com" \
     -w "$LLDAP_LDAP_USER_PASS" \
     -b "ou=people,dc=example,dc=com" \
     "(objectClass=person)" uid mail memberOf
   ```

## Authelia

Create an `authelia` user in LLDAP, add it to `lldap_password_manager` (or `lldap_strict_readonly` if you disable password reset and change), then merge `authelia-ldap-backend.yml` into Authelia's `configuration.yml`. Put the Authelia container on the same `auth` network so `ldap://lldap:3890` resolves.

## Backup

The volume has a fixed name (`lldap_data`), so this works from any directory:

```bash
docker compose stop lldap
docker run --rm -v lldap_data:/data -v "$PWD":/backup alpine \
  tar czf /backup/lldap-data-$(date +%F).tgz -C /data .
docker compose start lldap
```

Keep `.env` (especially `LLDAP_KEY_SEED`) in the same backup set.

## Clean up

```bash
docker compose down -v
```
