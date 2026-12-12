#!/usr/bin/env bash
# Lab 04/05: send one streaming chat request and print TTFT and total time measured by curl.
#   scripts/stream-test.sh http://localhost:8000 qwen2-5-1-5b
#   scripts/stream-test.sh http://localhost:8080/qwen2-5-7b qwen2-5-7b     # through the gateway
set -euo pipefail
BASE=${1:?base URL without /v1}
MODEL=${2:?served model name}

curl -sS -N "$BASE/v1/chat/completions" \
  -H 'Content-Type: application/json' \
  -o /dev/stderr \
  -w '\n\ntime_starttransfer (≈TTFT incl. network): %{time_starttransfer}s\ntime_total: %{time_total}s\n' \
  -d "{\"model\":\"$MODEL\",\"stream\":true,\"max_tokens\":64,\"messages\":[{\"role\":\"user\",\"content\":\"Explain KV cache in one sentence.\"}]}"
