# Lab 18 · Speculative decoding and a second engine

**Deliverable:** (A) Qwen2.5-7B with and without speculative decoding (draft model, n-gram) across
concurrency; (B) SGLang vs vLLM on the same model, revision and workloads.
**Hardware:** 1× L4 (g6.xlarge)
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/d-performance/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Part A · Speculative decoding

1. The baseline is the existing `qwen2-5-7b` release. Benchmark it with the concurrency sweep:
   ```bash
   benchmarks/run-bench.sh qwen2-5-7b Qwen/Qwen2.5-7B-Instruct benchmarks/workloads/spec-decode.env specdec-off
   ```
2. Deploy each variant in turn and benchmark it the same way:
   ```bash
   helm upgrade --install qwen2-5-7b-specdec-draft charts/vllm-model -n models \
     -f environments/dev/values/vllm-common.yaml -f environments/dev/values/models/qwen2-5-7b-specdec-draft.yaml
   benchmarks/run-bench.sh qwen2-5-7b-specdec-draft Qwen/Qwen2.5-7B-Instruct benchmarks/workloads/spec-decode.env specdec-draft
   ```
   Then the same with `qwen2-5-7b-specdec-ngram.yaml`. Only one 7B variant fits on the GPU at a time.
3. Record the acceptance rate (Inference dashboard panel, or
   `vllm:spec_decode_num_accepted_tokens_total / vllm:spec_decode_num_draft_tokens_total` from `/metrics`).
4. The random dataset is close to the worst case for n-gram drafting (nothing to copy from the prompt).
   Optional: a workload where the answer repeats the prompt (summarize or edit a given text) shows its best case.

**Expected shape:** ITL improves most at concurrency 1–4 and the gain shrinks or reverses at 16–32, because
the batch already keeps the GPU busy and rejected draft tokens become wasted work.

## Part B · SGLang vs vLLM

1. Deploy SGLang next to the vLLM `qwen2-5-1-5b` release (two GPUs, or one at a time):
   ```bash
   kubectl apply -n models -f engines/sglang-qwen2-5-1-5b.yaml
   kubectl -n models logs deploy/qwen2-5-1-5b-sglang | tail -20
   ```
2. Benchmark both engines with the same two workloads (the client is the same `vllm bench serve`):
   ```bash
   for w in baseline prefix-shared; do
     benchmarks/run-bench.sh qwen2-5-1-5b Qwen/Qwen2.5-1.5B-Instruct benchmarks/workloads/$w.env vllm-$w
     BASE_URL=http://qwen2-5-1-5b-sglang.models.svc:30000 DEPLOY=qwen2-5-1-5b-sglang \
       benchmarks/run-bench.sh qwen2-5-1-5b-sglang Qwen/Qwen2.5-1.5B-Instruct benchmarks/workloads/$w.env sglang-$w
   done
   ```
3. Compare their memory settings: vLLM `--gpu-memory-utilization 0.90` and SGLang `--mem-fraction-static 0.88`
   are not the same knob; record the KV cache size each one reports at startup and say how that affects the comparison.
4. Clean up: `kubectl delete -n models -f engines/sglang-qwen2-5-1-5b.yaml` and the spec-decode releases.

## Evidence to keep

- [ ] Spec decode: p50 ITL and throughput per concurrency, per method, plus acceptance rate
- [ ] SGLang vs vLLM: TTFT, ITL, throughput for both workloads, with KV cache sizes and versions
- [ ] A short "when would I pick which" note based on what you measured

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
