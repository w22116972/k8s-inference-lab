# 05 · OOM or preemption at high concurrency

Concepts and reasoning: [guide scenario 05](https://anderwang.com/k8s-inference-guide/troubleshooting/concurrency-oom-preemption/)
Alert: `KVCachePreemptions` (observability/rules/alerts.yaml)

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Benchmark `qwen2-5-7b` (max_num_seqs 16, short KV budget) at concurrency 64 with 4096-token inputs:

```bash
CONCURRENCIES=64 INPUT_LEN=4096 benchmarks/run-bench.sh qwen2-5-7b Qwen/Qwen2.5-7B-Instruct benchmarks/workloads/baseline.env preemption-test
```

## Diagnose

```bash
kubectl -n models exec deploy/qwen2-5-7b -- curl -s localhost:8000/metrics | grep -E 'kv_cache_usage|num_preemptions|num_requests_(running|waiting)'
kubectl -n models logs deploy/qwen2-5-7b | grep -i preempt
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Lower `max_num_seqs` or cap concurrency per replica at the gateway.
- Require `max_tokens` from clients; route long-context traffic to its own replica.
- Enable prefix caching for shared prefixes; add replicas.

## Verify

Same workload re-run: preemptions near 0, p95 TTFT within SLO; record the throughput change.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-concurrency-oom-preemption.md` and fill it in with the real timeline and evidence.
