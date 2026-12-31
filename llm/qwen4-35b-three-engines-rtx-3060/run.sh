#!/bin/bash
# Run every setup in rotating order: round 1 forward, round 2 backward, round 3 forward (thinking on only).
# One engine at a time on one GPU. Copy env.example to .env first.
set -u
cd "$(dirname "$0")" || exit 1
[ -f .env ] && . ./.env
: "${GPU:?GPU UUID, see nvidia-smi -L}" "${QWEN_DIR:?}" "${GEMMA_CACHE:?}" "${STRATA_DATA:?}"
GPU_INDEX=$(nvidia-smi -i "$GPU" --query-gpu=index --format=csv,noheader) || exit 1; BIND=${BIND:-127.0.0.1}; PORT=${PORT:-19010}; T=engine-bench; URL=http://$BIND:$PORT
LLAMACPP=${LLAMACPP:-ghcr.io/ggml-org/llama.cpp:server-cuda}; BEL=${BEL:-betelgeuse:0.10.1}; BEL_PATCHED=${BEL_PATCHED:-betelgeuse:0.10.1-diag}
STRATA=${STRATA:-ghcr.io/niko1221/strata:0.2.44-cuda13}
OUT=${OUT:-results/$(date +%Y%m%d-%H%M)}; STOP_STARTING_AFTER_MIN=${STOP_STARTING_AFTER_MIN:-225}; T0=$(date +%s)
mkdir -p "$OUT"

MSG='I have checked the sources enough. Now I write the answer.'
API=(--jinja --reasoning-budget 6144 --reasoning-budget-message "$MSG" --host 0.0.0.0 --port 8080)
S1=/models/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf; S2=/models/Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf
GEMMA=(-hf unsloth/gemma-4-12B-it-qat-GGUF:UD-Q4_K_XL --offline --spec-type draft-mtp --spec-draft-n-max 4 -ngl 999 -fa on
  -c 32768 -np 1 --cache-type-k q8_0 --cache-type-v q8_0 "${API[@]}")
# Betelgeuse "ordinary" Qwen4 profile. It needs the source build and an expert layout file, see betelgeuse/.
BEL_ENV=(-e BEL_EXPERT_LAYOUT=/calib/fit -e BEL_QSA_DIRECT=1 -e BEL_QSA_ROTATIONS=1 -e BEL_EXPERT_HOT_PER_LAYER=100 -e BEL_EXPERT_BACKING=pin
  -e BEL_EXPERT_SPLIT_BANK=1 -e BEL_EXPERT_VMM=1 -e BEL_MEM_GOVERNOR=1 -e BEL_EXPERT_SHORT_MMVQ=3 -e BEL_EXPERT_COMPACT_IDS=1
  -e BEL_CUDA_HC_UP=1 -e BEL_CUDA_HC_POST=1 -e BEL_EXEC_AVX2_CANDIDATES=1)
BEL_QWEN=(-m "$S1" --ple "$S2" -c 32768 -np 1 -ngl 99 -fa on -t 6 --load-mode none --lazy-mode on --cache-ram 0 --no-warmup --fit off
  --moe-cache-cpu-share 0 --kv-host-mib 512 -ot 'per_layer_token_embd\.weight=CPU' -b 2048 -ub 2048 --kv-hot-mib 180 --moe-cache-mib 8640
  --cuda-graph-min-free-mib 96 --backend-sampling -ctk nvfp4 -ctv nvfp4 --n-cpu-moe 25 "${API[@]}")

launch() { docker run -d --name $T --gpus "\"device=$GPU\"" --ulimit memlock=-1:-1 --shm-size 2g --stop-timeout 120 -e CUDA_DEVICE_ORDER=PCI_BUS_ID -p "$BIND:$PORT:8080" "$@" >/dev/null; }
strata() { launch -v "$QWEN_DIR:/models:ro" -v "$STRATA_DATA:/data" --entrypoint /usr/bin/tini "$STRATA" -- sh -c 'mkdir -p /data/state /data/home /data/install /data/Strata-data
  /opt/strata/terminal/bin/strata launch --no-tui --yes --no-api-key --access lan --port 8080 --data-dir /data/Strata-data --family qwen4-35b-a3b --model UD-IQ4_XS --model-path /models --context 32k --parallel 1 --vision off "$@" && exec sleep infinity' sh "$@"; }
start() {
  case $1 in
    a-llamacpp-qwen4) launch -v "$QWEN_DIR:/models:ro" --entrypoint /app/llama-server "$LLAMACPP" -m $S1 -c 32768 -np 1 -fa on --cache-type-k q8_0 --cache-type-v q8_0 --cache-ram 0 -b 2048 -ub 2048 "${API[@]}" ;;
    b-betelgeuse-qwen4) launch -v "$QWEN_DIR:/models:ro" -v "$PWD/betelgeuse:/calib:ro" "${BEL_ENV[@]}" "$BEL_PATCHED" "${BEL_QWEN[@]}" ;;
    c-strata-qwen4-mtp-off) strata --mtp off ;;
    d-strata-qwen4-mtp) strata --mtp on ;;
    e-llamacpp-gemma) launch -e LLAMA_CACHE=/models -v "$GEMMA_CACHE:/models:ro" --entrypoint /app/llama-server "$LLAMACPP" "${GEMMA[@]}" ;;
    f-betelgeuse-gemma) launch -e LLAMA_CACHE=/models -v "$GEMMA_CACHE:/models:ro" "$BEL" "${GEMMA[@]}" ;;
    g-betelgeuse-muse) launch -v "${MUSE_DIR:?}:/models:ro" "$BEL" -m /models/Muse-Glimmer-1.5-30B-FQ4-G256.gguf -c 65536 --parallel 1 --glimmer-mode agent --glimmer-draft /models/drafts/Muse-Glimmer-DFlash-mix.gguf --host 0.0.0.0 --port 8080 ;;
    *) echo "unknown setup $1"; return 1 ;;
  esac
}
PIDS=()
unwatch() { [ ${#PIDS[@]} -gt 0 ] && kill "${PIDS[@]}" 2>/dev/null; PIDS=(); }
stop() { unwatch; docker stop -t 30 $T >/dev/null 2>&1; docker rm -f $T >/dev/null 2>&1; }
trap stop EXIT; trap 'exit 1' INT TERM
ready() { # llama.cpp and Betelgeuse answer /health; Strata only lists its model once it is loaded
  for _ in $(seq 1 240); do
    curl -fsS -m 3 "$URL/v1/models" 2>/dev/null | python3 -c 'import json,sys; sys.exit(not json.load(sys.stdin).get("data"))' 2>/dev/null && { [[ $1 == *strata* ]] || curl -fsS -m 3 "$URL/health" >/dev/null 2>&1; } && return 0
    [ "$(docker inspect -f '{{.State.Running}}' $T 2>/dev/null)" = true ] || return 1; sleep 2
  done; return 1; }
bench() { # round, setup, extra bench.py arguments
  local R=$1 S=$2 F="$OUT/r$1-$2" t0 load; shift 2
  if [ $(( ($(date +%s) - T0) / 60 )) -ge "$STOP_STARTING_AFTER_MIN" ]; then echo "SKIPPED r$R $S: out of time"; return; fi
  stop; sleep 5; echo "== r$R $S $(date +%H:%M:%S)"; t0=$(date +%s)
  if start "$S" && ready "$S"; then
    load=$(( $(date +%s) - t0 ))
    stdbuf -oL nvidia-smi dmon -s putm -d 1 -o T > "$F.dmon" & PIDS+=($!)
    stdbuf -oL vmstat -n 1 > "$F.vmstat" & PIDS+=($!)
    local M; M=$(curl -s "$URL/v1/models" | python3 -c 'import json,sys; print(json.load(sys.stdin)["data"][0]["id"])')
    local X=(--sampling gemma); [[ $S == *qwen4* ]] && X=(--sampling qwen); [[ $S == *strata* ]] && X+=(--extra '{"reasoning_budget_tokens": 6144}')
    python3 bench.py --url "$URL" --model "$M" --setup "$S" --round "$R" --out "$F.json" "${X[@]}" "$@" &
    local BP=$!; PIDS+=("$BP"); wait "$BP" || echo "bench.py failed: r$R $S"; unwatch  # wait, so that a TERM signal is handled at once
    echo "{\"load_s\": $load, \"gpu_index\": $GPU_INDEX, \"ram\": \"$(docker stats --no-stream --format '{{.MemUsage}}' $T)\"}" | tee "$F.sys"
  else echo "FAILED TO START r$R $S"; docker logs --tail 15 $T 2>&1; fi
  docker logs $T > "$F.log" 2>&1  # stays local, see .gitignore
  stop
}

ALL=${SETUPS:-a-llamacpp-qwen4 b-betelgeuse-qwen4 c-strata-qwen4-mtp-off d-strata-qwen4-mtp e-llamacpp-gemma f-betelgeuse-gemma}
REV=$(printf '%s\n' $ALL | tac)
docker image inspect --format '{{index .RepoTags 0}} {{.Id}}' "$LLAMACPP" "$BEL" "$BEL_PATCHED" "$STRATA" | tee "$OUT/images.txt"
if [ "${1:-}" = smoke ]; then for S in $ALL; do bench 0 "$S" --modes "" ; done; exit; fi
for S in $ALL; do bench 1 "$S"; done
for S in $REV; do bench 2 "$S"; done
for S in $ALL; do bench 3 "$S" --modes on; done
[ -n "${MUSE_DIR:-}" ] && bench 1 g-betelgeuse-muse --modes "" --essays 3 --prefills 0
python3 score.py "$OUT" | tee "$OUT/report.md"
echo "DONE $(( ($(date +%s) - T0) / 60 )) min"
