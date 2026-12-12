#!/usr/bin/env bash
# Run a benchmark sweep inside the bench pod and copy the raw JSON results back.
#
#   benchmarks/run-bench.sh <served-model-name> <hf-model-id> <workload.env> <experiment-name>
#   e.g. benchmarks/run-bench.sh qwen2-5-1-5b Qwen/Qwen2.5-1.5B-Instruct benchmarks/workloads/baseline.env baseline
#
# Writes results/raw/<date>-<experiment>/ with one JSON per (input length, concurrency, repeat) plus
# metadata.txt (versions, node, parameters). The vllm bench CLI changed across releases: this targets
# v0.35.x; check `vllm bench serve --help` in the bench pod after an upgrade.
set -euo pipefail

MODEL=${1:?served model name}
HF_ID=${2:?Hugging Face model id (tokenizer)}
WORKLOAD=${3:?workload .env file}
EXPERIMENT=${4:?experiment name}
NS=${NS:-models}
POD=${POD:-bench}
BASE_URL=${BASE_URL:-http://${MODEL}.${NS}.svc:8000}

# Environment variables override the workload file, e.g. CONCURRENCIES=64 INPUT_LEN=4096 run-bench.sh ...
VARS="DATASET INPUT_LEN INPUT_LENS OUTPUT_LEN NUM_PROMPTS WARMUP_PROMPTS CONCURRENCIES REPEATS"
OVERRIDES=""
for v in $VARS; do
  if [ -n "${!v:-}" ]; then printf -v "OVR_$v" '%s' "${!v}"; OVERRIDES="$OVERRIDES $v"; fi
done
# shellcheck disable=SC1090
source "$WORKLOAD"
for v in $OVERRIDES; do o="OVR_$v"; printf -v "$v" '%s' "${!o}"; done
# INPUT_LEN / INPUT_LENS are set by the workload file (one or the other).
# shellcheck disable=SC2153
case " $OVERRIDES " in *" INPUT_LEN "*) INPUT_LENS=$INPUT_LEN ;; esac
# shellcheck disable=SC2153
INPUT_LENS=${INPUT_LENS:-${INPUT_LEN:-}}
[ -n "$INPUT_LENS" ] || { echo "workload sets neither INPUT_LEN nor INPUT_LENS" >&2; exit 1; }
OUT_DIR="results/raw/$(date +%Y%m%d)-${EXPERIMENT}"
mkdir -p "$OUT_DIR"

kubectl -n "$NS" get pod "$POD" >/dev/null 2>&1 || { echo "bench pod missing: kubectl apply -n $NS -f benchmarks/bench-pod.yaml" >&2; exit 1; }

{
  echo "date: $(date -u +%FT%TZ)"
  echo "model: $MODEL ($HF_ID)"
  echo "server image: $(kubectl -n "$NS" get deploy "$MODEL" -o jsonpath='{.spec.template.spec.containers[0].image}')"
  echo "server args: $(kubectl -n "$NS" get deploy "$MODEL" -o jsonpath='{.spec.template.spec.containers[0].args}')"
  echo "server node: $(kubectl -n "$NS" get pod -l app.kubernetes.io/instance="$MODEL" -o jsonpath='{.items[0].spec.nodeName}')"
  echo "client vllm: $(kubectl -n "$NS" exec "$POD" -- vllm --version 2>/dev/null || echo unknown)"
  echo "workload: $WORKLOAD"; cat "$WORKLOAD"
  for v in $OVERRIDES; do echo "override: $v=${!v}"; done
} > "$OUT_DIR/metadata.txt"

bench() { # input_len concurrency num_prompts result_name
  kubectl -n "$NS" exec "$POD" -- vllm bench serve \
    --backend openai-chat --endpoint /v1/chat/completions \
    --base-url "$BASE_URL" --model "$MODEL" --tokenizer "$HF_ID" \
    --dataset-name "$DATASET" --random-input-len "$1" --random-output-len "$OUTPUT_LEN" \
    --num-prompts "$3" --max-concurrency "$2" \
    --percentile-metrics ttft,tpot,itl,e2el --metric-percentiles 50,95,99 \
    --save-result --result-dir /results --result-filename "$4.json"
  kubectl -n "$NS" cp "$POD:/results/$4.json" "$OUT_DIR/$4.json"
}

echo "warm-up ($WARMUP_PROMPTS prompts, not recorded)"
bench "${INPUT_LENS%% *}" 8 "$WARMUP_PROMPTS" warmup && rm -f "$OUT_DIR/warmup.json"

for in_len in $INPUT_LENS; do
  for c in $CONCURRENCIES; do
    for r in $(seq 1 "$REPEATS"); do
      name="in${in_len}-c${c}-r${r}"
      echo "== $name"
      bench "$in_len" "$c" "$NUM_PROMPTS" "$name"
    done
  done
done

echo "raw results in $OUT_DIR; summarize with:"
echo "  python3 benchmarks/summarize.py $OUT_DIR [--price-per-hour <USD>]"
