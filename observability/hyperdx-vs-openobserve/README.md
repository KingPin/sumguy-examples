# HyperDX vs OpenObserve: Side-by-Side Compose Examples

Two self-hosted observability platforms side by side: HyperDX (ClickStack, ClickHouse-backed) and OpenObserve (single binary, object-storage friendly). Both accept OTLP and both offer session replay.

## What it does

The `hyperdx/` folder runs the ClickStack (HyperDX) all-in-one image. The `openobserve/` folder runs OpenObserve in local-disk mode with MinIO settings commented out. `otel_config.py` is a small FastAPI app that sends traces to whichever backend your environment variables point at.

## Prerequisites

- Docker and Docker Compose v2
- HyperDX: ClickStack recommends at least 4 GB RAM and 2 cores for testing
- Python 3 with venv

## How to run it

The ports bind to localhost. Docker's published ports skip `ufw`, and the first visitor to HyperDX can register, so widen them only on a network you trust.

**HyperDX:**

```bash
cd hyperdx/
docker compose up -d
# UI at http://localhost:8080, register on first visit
```

OTLP needs the ingestion API key from Team Settings, API Keys.

**OpenObserve:** change `ZO_ROOT_USER_PASSWORD` first. It needs upper case, lower case, a digit, and a symbol.

```bash
cd openobserve/
docker compose up -d
# UI at http://localhost:5080
```

**Send traces:**

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install fastapi uvicorn opentelemetry-sdk \
  opentelemetry-exporter-otlp-proto-http \
  opentelemetry-instrumentation-fastapi

# HyperDX
export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4318
export OTEL_EXPORTER_OTLP_HEADERS="authorization=YOUR_INGESTION_API_KEY"

# or OpenObserve
export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:5080/api/default
export OTEL_EXPORTER_OTLP_HEADERS="Authorization=Basic%20$(printf '%s' 'admin@example.com:Change-me-123!' | base64)"

python otel_config.py
curl http://localhost:8000/
```

## Article

https://sumguy.com/hyperdx-vs-openobserve/
