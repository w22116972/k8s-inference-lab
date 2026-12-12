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
BASE_URL=${BASE_URL:-http://${MODEL}.${NS}.svc:8000} # e.g. the llm-d router: http://routing-epp.models.svc:8081
DEPLOY=${DEPLOY:-$MODEL} # Deployment recorded in metadata.txt (differs for SGLang or P/D)

# Environment variables override the workload file, e.g. CONCURRENCIES=64 INPUT_LEN=4096 run-bench.sh ...
VARS="DATASET INPUT_LEN INPUT_LENS OUTPUT_LEN NUM_PROMPTS WARMUP_PROMPTS CONCURRENCIES REPEATS PREFIX_LEN NUM_PREFIXES"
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
  echo "base url: $BASE_URL"
  echo "server image: $(kubectl -n "$NS" get deploy "$DEPLOY" -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null || echo "n/a ($DEPLOY)")"
  echo "server args: $(kubectl -n "$NS" get deploy "$DEPLOY" -o jsonpath='{.spec.template.spec.containers[0].args}' 2>/dev/null || echo "n/a ($DEPLOY)")"
  echo "server node: $(kubectl -n "$NS" get pod -l app.kubernetes.io/instance="$DEPLOY" -o jsonpath='{.items[0].spec.nodeName}' 2>/dev/null || echo n/a)"
  echo "client vllm: $(kubectl -n "$NS" exec "$POD" -- vllm --version 2>/dev/null || echo unknown)"
  echo "workload: $WORKLOAD"; cat "$WORKLOAD"
  for v in $OVERRIDES; do echo "override: $v=${!v}"; done
} > "$OUT_DIR/metadata.txt"

dataset_args() { # input_len -> dataset flags
  case "$DATASET" in
    random) echo "--random-input-len $1 --random-output-len $OUTPUT_LEN" ;;
    prefix_repetition)
      [ "$1" -gt "${PREFIX_LEN:?PREFIX_LEN is required for prefix_repetition}" ] || { echo "INPUT_LEN must exceed PREFIX_LEN" >&2; exit 1; }
      echo "--prefix-repetition-prefix-len $PREFIX_LEN --prefix-repetition-suffix-len $(( $1 - PREFIX_LEN ))" \
           "--prefix-repetition-num-prefixes ${NUM_PREFIXES:?} --prefix-repetition-output-len $OUTPUT_LEN" ;;
    *) echo "unsupported DATASET=$DATASET (random, prefix_repetition)" >&2; exit 1 ;;
  esac
}

bench() { # input_len concurrency num_prompts result_name
  local ds
  ds=$(dataset_args "$1")
  # shellcheck disable=SC2086 # $ds is a list of flags
  kubectl -n "$NS" exec "$POD" -- vllm bench serve \
    --backend openai-chat --endpoint /v1/chat/completions \
    --base-url "$BASE_URL" --model "$MODEL" --tokenizer "$HF_ID" \
    --dataset-name "$DATASET" $ds \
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
