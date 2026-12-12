# 08 · Low GPU utilization, high TTFT

Concepts and reasoning: [guide scenario 08](https://anderwang.com/k8s-inference-guide/troubleshooting/low-util-high-ttft/)
Alert: `TTFTSLOBreach / RequestsQueueing` (observability/rules/alerts.yaml)

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Either set `engine.maxNumSeqs: 2` (requests queue inside vLLM), or add a CPU limit of `500m` to the container (tokenization is throttled). Lab branch only; revert afterwards.

## Diagnose

```bash
kubectl -n models exec deploy/qwen2-5-1-5b -- curl -s localhost:8000/metrics | grep -E 'num_requests_waiting|time_to_first_token'
kubectl -n models top pod -l app.kubernetes.io/instance=qwen2-5-1-5b
kubectl -n models exec deploy/qwen2-5-1-5b -- cat /sys/fs/cgroup/cpu.stat   # nr_throttled rising = CPU limit
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Remove or raise the CPU limit.
- Tune `max_num_seqs` / `max_num_batched_tokens`; enable prefix caching for shared prefixes.
- Scale on queue depth before queues build up.

## Verify

Waiting stays near 0 and p95 TTFT is back within the SLO; measure gateway latency separately.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-low-util-high-ttft.md` and fill it in with the real timeline and evidence.
