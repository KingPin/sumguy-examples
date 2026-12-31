# Same 35B model, three engines, one RTX 3060

Test kit for the SumGuy's Lab post [Same 35B Model, 3 Engines, One RTX 3060](https://sumguy.com/qwen4-35b-three-engines-rtx-3060/). It runs one Qwen4-35B-A3B GGUF through llama.cpp, Betelgeuse and Strata on a 12 GB card, with Gemma 4 12B as the control.

The wiki in `wiki/` belongs to a company that does not exist. `make_wiki.py` generates the pages, the 8 questions and the answer key from one table, so the key cannot drift from the pages.

## What is measured

| Test | What | Repeats |
|---|---|---|
| Essay | 600 tokens, short prompt | once per round, 3 rounds |
| Long prompt | the longest wiki prompt, 16 output tokens | once per round, 3 rounds |
| Wiki, thinking on | 8 questions, about 11k prompt tokens each | 3 rounds |
| Wiki, thinking off | the same 8 questions | 2 rounds |

Round 2 runs the engines in reverse order. Every engine start is followed by a discarded warm-up. Every prompt starts with a unique line, so all prompt speeds are for a cold prompt.

`score.py` checks the `FINAL_ANSWER` line of each answer. A value from the wrong site counts as `decoy`, a made-up value as `guessed`.

## Run it

Needs Docker with the NVIDIA runtime, Python 3.10+, `curl`, `vmstat`, about 60 GB of RAM and 90 GB of disk.

1. Download both `UD-IQ4_XS` parts from `unsloth/Qwen4-35B-A3B-GGUF`.
2. Fill `GEMMA_CACHE` with Gemma 4 12B and its MTP drafter, about 8 GB. This loads it once on the CPU. Press Ctrl-C when it says `listening on`:
   ```bash
   docker run --rm -it -e LLAMA_CACHE=/models -v /srv/models/gemma:/models \
     --entrypoint /app/llama-server ghcr.io/ggml-org/llama.cpp:server-cuda \
     -hf unsloth/gemma-4-12B-it-qat-GGUF:UD-Q4_K_XL --spec-type draft-mtp -ngl 0 -c 2048
   ```
3. Build the Betelgeuse images in `betelgeuse/` (put the v0.10.1 Linux release tarball there as `bel.tar.gz`):
   ```bash
   docker build -t betelgeuse:0.10.1 -f Dockerfile.release .
   docker build -t betelgeuse-build:0.10.1 --target build -f Dockerfile.src .
   docker build -t betelgeuse:0.10.1-src -f Dockerfile.src .
   docker build -t betelgeuse:0.10.1-diag -f Dockerfile.diag .
   ```
4. `cp env.example .env` and edit it.
5. `python3 make_wiki.py && python3 score.py --self-test`
6. `./run.sh smoke` starts each setup once with one essay and one long prompt. `./run.sh` is the full run. Ours took 2.5 hours. It starts no new setup after 225 minutes.

`betelgeuse/fit` is the expert layout for the Betelgeuse Qwen4 profile. It comes from a trace of six generic prompts (`BEL_QWEN4_TRACE`, then `place_experts.py`), not from the wiki questions.

## Our run

`results/full/` holds the raw answers, GPU and CPU samples, and `report.md` from December 31, 2026. Versions: llama.cpp b13499, Betelgeuse v0.10.1, Strata image 0.2.44.

- The Strata image updated its engine from 0.1.94 to 0.1.99 at every start, so the image tag does not pin the engine. All Strata results here are from 0.1.99.
- `c-strata-qwen4-mtp-off` was called `c-strata-qwen4-nodraft` during the run and was renamed afterwards, in the file names and inside the JSON. The old name was wrong: with MTP off, Strata still drafts by matching earlier text.
- Betelgeuse with Gemma answered `USB stick` twice where the key says `USB`. The scorer counts that as wrong. We left the scorer as it was during the run.
- No Qwen4 answer came near the 6,144-token thinking limit, so these runs do not show whether Strata enforces it.

## Limits

- One machine, one user at a time, one quantization. The card runs at PCIe Gen3 x8.
- Each engine runs with the best settings found for it. This does not isolate the engine cores. For Qwen4, Betelgeuse uses a 4-bit KV cache and llama.cpp an 8-bit one, and only Strata drafts tokens. Muse runs at 64k context, everything else at 32k.
- Betelgeuse is a source build with a small patch (`diag-patch.py`), because the v0.10.1 release binary cannot run its own Qwen4 profile.
- Strata gets the thinking budget per request and has no budget message. Load times are not comparable: every Strata start downloads its engine update and checks 32 GB of model files, and Betelgeuse skips its internal warm-up for Qwen4.
- Eight questions are a sanity check, not a quality ranking.
