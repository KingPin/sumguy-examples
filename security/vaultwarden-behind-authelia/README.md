# Vaultwarden Behind Authelia

Vaultwarden with Authelia forward auth in front of it, using Caddy as the
reverse proxy, with a path split that does not break the Bitwarden mobile,
desktop, CLI, or browser-extension clients.

Article: https://sumguy.com/vaultwarden-behind-authelia/

## The point of this example

Most published configs for this stack put `/identity` behind the `two_factor`
policy. That path carries `/identity/accounts/prelogin` and
`/identity/connect/token`, the first two calls every Bitwarden client makes, so
protecting it means no native client can log in at all. The web vault still
works, which is why the mistake survives review.

`/attachments/*` has the same problem: it is a client download route with its
own signed token in the query string, not a human-facing page.

The bypass list here is the full set of client paths:

```
/api/*  /identity/*  /attachments/*  /icons/*
/events/*  /notifications/*  /.well-known/*  /alive
```

Authelia is left guarding `/` (web vault UI) and `/admin`. That is a smaller
surface than most guides claim. Anyone holding your master password can still
authenticate at `/identity/connect/token` and sync the vault without seeing an
Authelia prompt, so Vaultwarden's own two-step login stays mandatory and
fail2ban covers the rest.

## Files

| File | What it is |
| --- | --- |
| `compose.yaml` | Caddy, Authelia, Redis, Postgres, Vaultwarden |
| `Caddyfile` | The path split, using mutually exclusive `handle` blocks |
| `authelia/configuration.yml` | Authelia 4.39 config, access control rules |
| `authelia/users.yml` | File-backed user database |
| `gen-secrets.sh` | Creates the secret files the compose file mounts |
| `backup-vaultwarden.sh` | SQLite-safe backup of Vaultwarden and Authelia |
| `fail2ban/` | Filter and jail for the bypassed login path |

## Prerequisites

Tested with:

- Vaultwarden 1.37.4 (the compose file now pins 1.38.0 for its security fixes)
- Authelia 4.39.20
- Caddy 2.11
- PostgreSQL 18, Redis 8.10
- Docker Engine 27+ with Compose v2

You need two DNS records pointing at the host, on the same parent domain:
`vault.yourdomain.com` and `auth.yourdomain.com`. Authelia's session cookie is
scoped to the parent domain, so the portal cannot live on a different one.

## How to run it

1. Replace every `yourdomain.com` in `compose.yaml`, `Caddyfile`, and
   `authelia/configuration.yml` with your own domain.
2. Generate the secrets:
   ```bash
   ./gen-secrets.sh
   ```
3. Put your real SMTP password in `authelia/secrets/smtp_password`.
4. Generate an Authelia password hash and paste it into `authelia/users.yml`:
   ```bash
   docker run --rm authelia/authelia:4.39 \
     authelia crypto hash generate argon2 --password 'YourPasswordHere'
   ```
5. Generate the Vaultwarden admin token and paste it into `compose.yaml`,
   doubling every `$` in the hash (`$$argon2id$$v=19$$...`):
   ```bash
   docker run --rm -it vaultwarden/server:1.38.0 /vaultwarden hash --preset owasp
   ```
6. Bring it up:
   ```bash
   docker compose up -d
   docker compose logs -f authelia
   ```
   Wait for `Startup complete`.
7. Browse to `https://vault.yourdomain.com`, get redirected to the Authelia
   portal, log in, and enroll TOTP.
8. Install fail2ban (`sudo apt install fail2ban`), set `logpath` in
   `fail2ban/vaultwarden.local`, copy the two files to the paths named in their
   first lines, then run `sudo systemctl restart fail2ban` and
   `sudo fail2ban-client status vaultwarden`.

## Verifying the bypass list

Do these in order. Test 2 is the one that catches the common mistake:

1. Browse to `https://vault.yourdomain.com`. You should hit Authelia first.
2. **Sign out of the Bitwarden mobile app completely, then sign back in.** A
   cached session hides a broken `/identity`, so testing sync on an
   already-logged-in app proves nothing. A login error here means `/identity/*`
   is missing from the bypass list.
3. Download a file attachment on mobile. This exercises `/attachments/*`.
4. Browse to `/admin`. You should get Authelia, then the token prompt.

## Optional: Bitwarden Send links

Send links (`https://vault.yourdomain.com/#/send/<id>/<key>`) stop at the
Authelia portal. The part after `#` never reaches the server, so no access
rule can single them out. The commented blocks in `Caddyfile` and
`compose.yaml` add a `send.yourdomain.com` host that serves the web vault
without forward auth and returns 403 for `/admin`.

To enable it, uncomment all three pieces (the `send.` site block, the
`header` line in the `vault.` block, and `ALLOWED_CONNECT_SRC`), add a DNS
record for `send.yourdomain.com`, and swap `vault.` for `send.` in a Send link
before sharing it. Text Sends need only the site block. File Sends also need
the other two lines, because the download URL is built from `DOMAIN` and the
browser on `send.` must fetch it cross-origin. Tested on Vaultwarden 1.37.4.

## Backup and restore

Set `STACK_DIR` and `BACKUP_DIR` in `backup-vaultwarden.sh`, install
`sqlite3` on the host, and run the script as root. To restore onto a host with
the stack stopped and empty volumes (this overwrites what is there):

```bash
cd /path/to/your/stack
B=/mnt/offsite/vaultwarden-backups/20270101-020000   # the backup you want

# Your compose.yaml and Caddyfile go back before any `docker compose` command
sudo cp "$B/compose.yaml" "$B/Caddyfile" .
sudo chown "$USER": compose.yaml Caddyfile

# Config and secrets go back first: Postgres takes its password from them
mkdir -p authelia
sudo cp -a "$B/authelia-config/." authelia/

# Authelia database, into a freshly initialised Postgres
docker compose up -d postgres
until docker exec authelia_postgres pg_isready -h 127.0.0.1 -U authelia; do sleep 2; done
sudo cat "$B/authelia.sql.gz" | gunzip \
  | docker exec -i authelia_postgres psql -v ON_ERROR_STOP=1 -U authelia authelia

# Vaultwarden data, with the container created but not running
docker compose up --no-start vaultwarden
DATA=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/data"}}{{.Source}}{{end}}{{end}}' vaultwarden)
sudo rm -f "$DATA/db.sqlite3-wal" "$DATA/db.sqlite3-shm"
for item in db.sqlite3 rsa_key.pem config.json attachments sends; do
  if sudo test -e "$B/$item"; then sudo cp -a "$B/$item" "$DATA/"; fi
done

docker compose up -d
```

## Notes

- `WEBSOCKET_ENABLED` no longer exists. Vaultwarden serves the notifications
  hub on the main HTTP port and the current variable is `ENABLE_WEBSOCKET`,
  which defaults to `true`. Nothing to set.
- `IP_HEADER` is set to `X-Forwarded-For` and the Caddyfile also sets
  `X-Real-IP`. Without one of the two, every failed login logs the Caddy
  container's address and fail2ban bans your own proxy.
- Authelia's `regulation.modes` defaults to `['user']`, which bans the account
  rather than the source IP. Both modes are enabled here.
- Secrets are supplied only through `_FILE` environment variables. Authelia
  refuses to start if a value is set in both the config file and an env var.
- `authelia/secrets/` is gitignored. Do not commit it.

- The optional Authelia OIDC provider block for Vaultwarden SSO is in the
  article rather than here; this example covers the ForwardAuth setup.
