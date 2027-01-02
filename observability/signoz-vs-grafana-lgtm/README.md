# SigNoz vs Grafana LGTM Stack: Side-by-Side Compose Examples

Two complete observability stacks for home lab evaluation: the Grafana LGTM stack (Loki + Grafana + Tempo + Mimir) assembled from individual components, and SigNoz as a unified alternative. Both accept OpenTelemetry data via OTLP.

## What it does

The `lgtm/` folder has a minimal Grafana LGTM Compose file requiring five containers and several config files before a single trace is sent. The `signoz/` folder has a Foundry casting file, which generates and starts the SigNoz stack. `instrumentation.py` at the root is a shared example showing how OTLP wiring works with either backend.

## Prerequisites

- Docker 27.x and Docker Compose v2 (`docker compose`, not `docker-compose`)
- 8 GB RAM minimum (ClickHouse-based SigNoz stack); the LGTM stack is lighter but Mimir adds overhead
- Note: the LGTM `docker-compose.yml` is a skeleton — you must supply `prometheus.yml`, `mimir.yaml`, `loki.yaml`, `tempo.yaml`, and Grafana provisioning YAML files before it will start cleanly

## How to run it

**SigNoz stack:**

```bash
curl -fsSL https://signoz.io/foundry.sh | bash   # installs foundryctl
cd signoz/
foundryctl cast -f casting.yaml
# UI at http://localhost:8080
# OTLP gRPC: localhost:4317
# OTLP HTTP: localhost:4318
```

The ports are published on all interfaces. Create your account right away and firewall the host if it is reachable from outside.

**LGTM stack** (after adding the required config files):

```bash
cd lgtm/
docker compose up -d
# Grafana UI at http://localhost:3000 (admin / changeme)
```

**Run the instrumentation example** (against SigNoz):

From the example's root folder (Ubuntu 24.04 and Debian 13 refuse a system-wide `pip install`, so this uses a virtual environment):

```bash
sudo apt install -y python3-venv
python3 -m venv .venv && . .venv/bin/activate
pip install opentelemetry-sdk opentelemetry-exporter-otlp
python instrumentation.py
```

## Article

https://sumguy.com/signoz-vs-grafana-lgtm/
