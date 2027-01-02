# paperless-ai-vs-paperless-gpt

Compose file that runs Paperless-AI, paperless-gpt, or both next to an existing Paperless-ngx, with one local Ollama for the language and vision models. Each tool is scoped by tags so they never process the same document.

Article: https://sumguy.com/paperless-ai-vs-paperless-gpt/

## Prerequisites

- Docker with Compose v2
- A running Paperless-ngx stack. This example joins its Docker network (`PAPERLESS_NETWORK`, default `paperless_default`) and reaches it at `PAPERLESS_URL` (default `http://webserver:8000`).
- Two Paperless-ngx users with API tokens, one per tool. Paperless-AI's user needs permission to view and change documents, tags, correspondents, document types and custom fields.
- Optional: NVIDIA Container Toolkit and the `deploy` block in `compose.yaml` for GPU inference.

Versions pinned in `compose.yaml`: `clusterzx/paperless-ai:4.9.3`, `icereed/paperless-gpt:v0.31.0`, `ollama/ollama:latest`. Checked against the tag lists on Docker Hub and the Ollama library in December 2026. Paperless-ngx was at v3.5.1 then. The paperless-gpt README names 2.20.x and 3.0.0 beta as its tested versions.

## Run it

1. Create the two tokens (`POST /api/token/` on your Paperless-ngx) and copy the env file:

   ```bash
   cp .env.example .env
   # edit .env: PAPERLESS_AI_TOKEN, PAPERLESS_GPT_TOKEN, PAPERLESS_NETWORK
   ```

2. Start Ollama and pull the models:

   ```bash
   docker compose up -d ollama
   docker compose exec ollama ollama pull qwen3:8b
   docker compose exec ollama ollama pull minicpm-v
   ```

3. Start one tool or both:

   ```bash
   docker compose --profile ai up -d            # Paperless-AI on http://127.0.0.1:3000
   docker compose --profile gpt up -d           # paperless-gpt on http://127.0.0.1:8080
   docker compose --profile ai --profile gpt up -d
   ```

4. Open the web UI. Paperless-AI's setup wizard creates your account on first visit. Because the compose file sets `PAPERLESS_API_TOKEN`, the wizard asks for a setup code first: find it with `docker compose logs paperless-ai`.

## How the scope works

| Tool | Trigger tag | Never touches |
| --- | --- | --- |
| Paperless-AI | `ai-process` (`TAGS`, removed after processing; scheduled scan only) | documents tagged `paperless-gpt`, `paperless-gpt-auto` or `paperless-gpt-ocr-auto` (`EXCLUDE_TAGS`) |
| paperless-gpt | `paperless-gpt` (manual review), `paperless-gpt-auto` (automatic), `paperless-gpt-ocr-auto` (OCR) | documents without its tags |

Paperless-AI is also set to pick only existing tags, correspondents and document types. paperless-gpt does not create new tags (`CREATE_NEW_TAGS=false`) and keeps correspondents and types already set (`PRESERVE_EXISTING_METADATA=true`).

Both tools use a context size of 16,384 so Ollama does not reload the model when they take turns.

## Notes

- The Paperless-AI webhook ignores `TAGS`. It processes every document sent to it unless the document has an `EXCLUDE_TAGS` tag. If you add a Paperless-ngx webhook workflow, filter its trigger on the `ai-process` tag.
- Both web UIs are bound to `127.0.0.1`. paperless-gpt has no built-in authentication. Put an authenticating reverse proxy or a VPN in front before exposing either one.
- The optional Paperless-AI OCR block in `compose.yaml` is commented out. Uncomment it to read scans with a vision model through Ollama.
- Take a backup first: `docker compose exec -T webserver document_exporter ../export` (run in your Paperless-ngx stack).
- Undo: both tools have a history page with undo. paperless-gpt keeps its history in `./db`.
