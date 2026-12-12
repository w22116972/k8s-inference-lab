# 04 · Model fails to start with CUDA OOM

Concepts and reasoning: [guide scenario 04](https://anderwang.com/k8s-inference-guide/troubleshooting/startup-cuda-oom/)
Alert: `ModelServerRestarting` (observability/rules/alerts.yaml)

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Set `engine.maxModelLen: 32768` and `engine.maxNumSeqs: 256` for `qwen2-5-7b` on one L4 (lab branch only). vLLM refuses to start because the KV cache cannot hold the configured length.

Revert the values change.

## Diagnose

```bash
kubectl -n models logs deploy/qwen2-5-7b --previous | grep -iE 'memory|kv cache|max_model_len|OutOfMemory'
kubectl -n models get deploy qwen2-5-7b -o jsonpath='{.spec.template.spec.containers[0].args}'
```

Log-based alert (CUDA OOM is an in-process exception, not a cgroup OOM):

```text
Loki:        sum by (pod) (count_over_time({namespace="models"} |= "CUDA out of memory" [5m])) > 0
CloudWatch:  fields @timestamp, kubernetes.pod_name | filter @message like /CUDA out of memory/
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Lower `--max-model-len` first; then `--max-num-seqs`.
- Use a smaller or quantized model, or TP=2.
- Keep `gpu-memory-utilization` below about 0.95 and make sure nothing else uses the GPU.

## Verify

Startup log shows KV cache capacity ≥ max_model_len × expected concurrency; restarts stay at 0. Estimate first with the guide's VRAM calculator.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-startup-cuda-oom.md` and fill it in with the real timeline and evidence.
