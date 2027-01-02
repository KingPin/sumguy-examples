# Backrest: a web UI and scheduler for restic

Companion files for https://sumguy.com/backrest-restic-web-ui/

Runs [Backrest](https://github.com/garethgeorge/backrest) in Docker Compose with
its repo, plan, schedules and admin user declared in one JSON file (the
declarative external config added in Backrest v1.15). The test script runs a
backup through the API, then restores it with the plain restic CLI to show the
repository does not depend on Backrest.

## Files

| File | What it does |
| --- | --- |
| `compose.yaml` | Backrest pinned to `v1.15.1`, UI on `127.0.0.1:9898`, `/readyz` healthcheck. |
| `declarative/external-config.json` | One local repo (`/repos/local`), one nightly plan for `/userdata`, monthly prune and check, one `admin` user. Secrets are read from files with `${file:...}`. |
| `setup.sh` | Generates `secrets/repo-password`, `secrets/admin-bcrypt` (and the matching `secrets/admin-password`), plus a few sample files. Never overwrites an existing secret. |
| `test.sh` | Starts the stack, waits for `/readyz`, triggers the plan over the API, lists snapshots and runs a restore drill with `restic` directly. |

`secrets/`, `state/`, `sample-data/` and `restore/` are created locally and are gitignored. Restore from the UI into `/restore`.

## Prerequisites and tested versions

- Docker with the Compose plugin (tested on Docker 29, linux/amd64)
- `curl` and `bash` on the host
- Tested on 2026-12-12 with `ghcr.io/garethgeorge/backrest:v1.15.1`, which bundles restic 0.20.0
- `setup.sh` pulls `httpd:2.4-alpine` once to make the bcrypt hash with `htpasswd`

## How to run

```bash
./test.sh
```

Expected last line: `PASS: restore drill matches the source`.

Then open http://127.0.0.1:9898 and log in as `admin` with the password in
`secrets/admin-password`. Set `BACKREST_ADMIN_PASSWORD` before the first
`./setup.sh` to choose your own.

To back up real data, change the `./sample-data:/userdata:ro` and
`./state/repos:/repos` mounts in `compose.yaml`, and store a copy of
`secrets/repo-password` somewhere outside this machine. Without it the
repository cannot be restored.

## Changing the config

Edit `declarative/external-config.json`, validate it, then reload:

```bash
docker run --rm -v "$PWD/declarative:/etc/backrest:ro" \
  ghcr.io/garethgeorge/backrest:v1.15.1 \
  /backrest --validate-config --external-config /etc/backrest/external-config.json

docker exec backrest sh -c 'kill -HUP $(pidof backrest)'
```

Two things seen on v1.15.1 while testing:

- `docker kill -s HUP backrest` does not reload. The container exits with code
  129 and `restart: unless-stopped` does not restart it. Send the signal to the
  `backrest` process inside the container, as above.
- The config is mounted as a directory on purpose. A single-file bind mount
  keeps pointing at the old file after an editor (or `sed -i`) replaces it, so
  the container reloads stale content.

In this mode the UI cannot edit repos, plans or users. To manage everything in
the UI instead, remove the `BACKREST_EXTERNAL_CONFIG` line and the
`./declarative` mount before the first start. Backrest refuses to start without
the external config once `state/config/config.json` was created in this mode.

## Clean up

```bash
docker compose down
docker run --rm -v "$PWD:/kit" alpine rm -rf /kit/state   # files are root-owned
rm -rf secrets sample-data
docker run --rm -v "$PWD:/kit" alpine rm -rf /kit/restore
```
