# Lab 15 · Quantization

**Deliverable:** Qwen2.5-7B-Instruct on one L4 in BF16, FP8 (W8A8, quantized at load time) and AWQ INT4,
compared on memory, KV cache capacity, latency, throughput and a quality spot check.
**Hardware:** 1× L4 (g6.xlarge)
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/i-parallelism-quantization/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Deploy one variant at a time (the BF16 one is the existing `qwen2-5-7b` release):
   ```bash
   # order: qwen2-5-7b (BF16, existing), qwen2-5-7b-fp8, qwen2-5-7b-awq
   helm upgrade --install qwen2-5-7b-fp8 charts/vllm-model -n models \
     -f environments/dev/values/vllm-common.yaml -f environments/dev/values/models/qwen2-5-7b-fp8.yaml
   ```
2. From each startup log, record weight memory, the KV cache size and the kernel vLLM picked:
   ```bash
   kubectl -n models logs deploy/qwen2-5-7b-fp8 | grep -i -E "model weights|KV cache|maximum concurrency|quantiz|marlin|fp8"
   ```
3. Benchmark each variant with the baseline workload:
   ```bash
   benchmarks/run-bench.sh qwen2-5-7b-fp8 Qwen/Qwen2.5-7B-Instruct benchmarks/workloads/baseline.env quant-fp8
   benchmarks/run-bench.sh qwen2-5-7b-awq Qwen/Qwen2.5-7B-Instruct-AWQ benchmarks/workloads/baseline.env quant-awq
   ```
4. Quality spot check: send the same 20 prompts with `temperature: 0` to each variant and compare the answers
   side by side (short factual questions, a bit of arithmetic, one code task). This is a sanity check, not an
   evaluation: say so in the result.
5. Optional, one variable more: add `engine.kvCacheDtype: fp8` to the FP8 values and record how many more
   tokens fit in the KV cache.
6. Clean up: `helm uninstall qwen2-5-7b-fp8 qwen2-5-7b-awq -n models`.

## What to expect and explain

- Decode reads every weight once per step, so fewer bytes per weight → faster decode at small batches, and
  more VRAM left for KV cache → more concurrent sequences. Prefill gains depend on whether the kernel
  computes in low precision (FP8 W8A8 on Ada: yes) or dequantizes first (AWQ: weight-only, FP16 compute).
- AWQ is a different checkpoint; FP8 here is the same checkpoint quantized online. Both can change answers.

## Evidence to keep

- [ ] Table: weights GB, KV cache tokens, p50/p95 TTFT and ITL, throughput, per variant
- [ ] Kernel / quantization method each run used (from the log)
- [ ] Quality spot check notes

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
