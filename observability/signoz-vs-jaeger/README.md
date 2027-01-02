# SigNoz vs Jaeger: Side-by-Side Compose Examples

Two backends side by side: Jaeger v2 with Elasticsearch storage, and SigNoz deployed by Foundry. Both accept OTLP on the same ports, so the instrumentation code doesn't change between them. Run one at a time.

## What it does

`jaeger/` holds a Compose file and the Jaeger v2 config for Elasticsearch. `signoz/` holds the `casting.yaml` that Foundry turns into a Compose stack. `instrumentation.py` sends one test span to whichever backend is listening.

## Prerequisites

- Docker Engine and Docker Compose v2
- Jaeger stack: 2 GB RAM minimum (Elasticsearch is the heavy piece)
- SigNoz stack: 4 GB RAM allocated to Docker at minimum, 8 GB is more comfortable
- Python 3 with venv

## How to run it

Neither UI is safe on a public network. Jaeger has no login, and SigNoz gives the admin account to the first visitor. Docker's published ports skip `ufw`.

**Jaeger (Elasticsearch-backed):**

```bash
cd jaeger/
docker compose up -d
# UI at http://localhost:16686
```

**Quick single-node Jaeger** (in-memory, dev only):

```bash
docker run -d --name jaeger \
  -p 127.0.0.1:16686:16686 \
  -p 127.0.0.1:4317:4317 \
  -p 127.0.0.1:4318:4318 \
  jaegertracing/jaeger:2.23.0
```

**SigNoz:** stop Jaeger first, then:

```bash
curl -fsSL https://signoz.io/foundry.sh | bash
cd signoz/
foundryctl cast -f casting.yaml
# UI at http://localhost:8080
```

**Send a test trace:**

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install opentelemetry-sdk opentelemetry-exporter-otlp-proto-grpc
python instrumentation.py
```

## Article

https://sumguy.com/signoz-vs-jaeger/
