# Hoist bench: Bash v1.9.2 vs Go v2.0.0-rc.2 vs Go v2.2.1

Companion to [My Go Rewrite Was 15x Slower Than Bash](https://sumguy.com/go-rewrite-slower-than-bash/) on SumGuy's Ramblings (Part 1: [Bash to Go: Rewriting a 3,000-Line Script](https://sumguy.com/bash-to-go-rewrite/)).

`bench.sh` times three versions of [Hoist](https://github.com/KingPin/hoist) on the same host, back to back:

| Name in results | Version | Command |
|---|---|---|
| `v1live` | v1.9.2 (Bash) | live run: `docker compose pull` per service, then digest compare |
| `v1dry` | v1.9.2 (Bash) | `--dry-run` (never contacts a registry) |
| `rc2chk` | v2.0.0-rc.2 (Go) | `--check` (sequential `docker manifest inspect`) |
| `v221chk` | v2.2.1 (Go) | `--check --verbose` (parallel, shared lookups, direct HTTPS for Docker Hub and GHCR) |
| `v221dry` | v2.2.1 (Go) | `--dry-run` (includes the Compose preflight) |

Each run records wall-clock seconds, the exit code, and the anonymous Docker Hub `ratelimit-remaining` value before and after (read with a HEAD request against `ratelimitpreview/test`, which does not count as a pull).

## Prerequisites

- Linux host with Docker Engine and the Compose plugin, with some Compose services labelled for Hoist
- `bash`, `curl`, `jq`, `bc`
- Tested 2026-12-18 on two ARM64 hosts (Docker Engine, classic image store)

## How to run

1. Make a bench directory and copy the files in:

   ```bash
   mkdir -p /tmp/hoist-bench && cp bench.sh configs/*.conf /tmp/hoist-bench/
   cd /tmp/hoist-bench
   ```

2. Download the three versions from the [Hoist releases](https://github.com/KingPin/hoist/releases) (use `linux-amd64` on x86):

   ```bash
   curl -fsSLo hoist-v1.sh https://github.com/KingPin/hoist/releases/download/v1.9.2/hoist.sh
   curl -fsSLo hoist-rc2 https://github.com/KingPin/hoist/releases/download/v2.0.0-rc.2/hoist-linux-arm64
   curl -fsSLo hoist-v221 https://github.com/KingPin/hoist/releases/download/v2.2.1/hoist-linux-arm64
   chmod +x hoist-rc2 hoist-v221
   ```

   Check each file against its `.sha256` asset on the same release page.

3. Run it. `HOIST_V2` points at the v2.2.1 binary (default `/usr/local/bin/hoist`):

   ```bash
   HOIST_V2=/tmp/hoist-bench/hoist-v221 bash bench.sh
   ```

**Warning:** `v1live` is a real update run. If an image has a newer version, Bash v1 pulls it and recreates the container. Run it on a host where that is acceptable. The configs turn off pruning, webhooks and the self-update check.

RC2 uses about 10 counted pulls per run on a 3-service host. On a big host, RC2 can use up an anonymous Docker Hub allowance (100 per 6 hours per IP) in a few runs. Later runs then report "registry rate limit reached" and finish fast, which makes them look quicker than they are.

## Results

`results/small-box.tsv`: 3 services, 4 containers. `results/vps.tsv`: 87 containers, 37 selected services. Times in seconds.

| Host | Bash v1.9.2 live | Go RC2 `--check` | Go v2.2.1 `--check` | Bash `--dry-run` | Go v2.2.1 `--dry-run` |
|---|---|---|---|---|---|
| small box | 2.94 | 45.0 | 2.03 | 0.18 | 0.51 |
| VPS | 12.5 | 395 | 24.7 | 3.9 | 5.9 |

Medians of rounds 1 to 3, with these exceptions on the VPS:

- **RC2, 395 s:** the warm-up run. Round 2 also finished clean, at 397.6 s. Rounds 1 and 3 hit Docker Hub rate limits (their logs say "registry rate limit reached"), so they are not comparable. Every RC2 run exits 1 because RC2 cannot check 2 locally built images. v2.2.1 skips those as "local builds".
- **v2.2.1, 24.7 s:** median of the warm-up, round 1 and round 2. Round 3 (exit 1, 30.7 s) hit the rate limit.

The per-service logs are not included because they list private service names.
