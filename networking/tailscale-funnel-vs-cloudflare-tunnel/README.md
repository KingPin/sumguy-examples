# Tailscale Funnel vs Cloudflare Tunnel

Companion files for [Tailscale Funnel vs Cloudflare Tunnel](https://sumguy.com/tailscale-funnel-vs-cloudflare-tunnel/).

The same test app (`traefik/whoami`) published to the internet two ways, with no router port forward:

- **Funnel:** a Tailscale sidecar container terminates TLS on your host and serves `https://whoami.<your-tailnet>.ts.net`.
- **Tunnel:** a `cloudflared` container dials out to Cloudflare, which serves the hostname you map in the dashboard.

## Files

- `compose.funnel.yml`: Tailscale sidecar plus whoami sharing its network namespace.
- `ts-config/funnel.json`: serve config. `AllowFunnel` set to `true` makes it public; without it the service is tailnet-only (Serve).
- `compose.tunnel.yml`: `cloudflared` with a remotely-managed tunnel token, plus whoami.
- `.env.example`: copy to `.env` and fill in.

## Prerequisites

- Docker with Compose v2.
- Funnel: a tailnet with MagicDNS and HTTPS certificates enabled, the `funnel` node attribute in the tailnet policy file, and an auth key. HTTPS certificates publish machine names in Certificate Transparency logs.
- Tunnel: a domain with DNS on Cloudflare and a tunnel created in the Zero Trust dashboard. Add a public hostname (for example `app.example.com`) with service `http://whoami:80`.

Pinned versions (December 2026): `tailscale/tailscale:v1.106.3`, `cloudflare/cloudflared:2026.11.2`, `traefik/whoami:v1.12.0`. Both Compose files are validated with `docker compose config`.

## Run

```bash
cp .env.example .env    # fill in TS_AUTHKEY and/or CF_TUNNEL_TOKEN

# Funnel
docker compose -f compose.funnel.yml up -d
docker compose -f compose.funnel.yml exec ts-whoami tailscale funnel status

# Tunnel
docker compose -f compose.tunnel.yml up -d
docker compose -f compose.tunnel.yml logs cloudflared
```

Test the public URL from a device that is not on your tailnet (a phone on mobile data). New Funnel DNS records can take up to 10 minutes to appear.

## Tear down

```bash
docker compose -f compose.funnel.yml down -v
docker compose -f compose.tunnel.yml down
```

Revoke the auth key and delete the tunnel when you are done testing.
