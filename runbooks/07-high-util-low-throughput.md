# 07 · High GPU utilization, low throughput

Concepts and reasoning: [guide scenario 07](https://anderwang.com/k8s-inference-guide/troubleshooting/high-util-low-throughput/)
Alert: None yet; see the guide's signal for this scenario.

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Benchmark at concurrency 1 and compare with concurrency 16 (baseline workload). At concurrency 1, GPU utilization is already high but tokens/s is low.

## Diagnose

```bash
kubectl -n models exec deploy/qwen2-5-1-5b -- curl -s localhost:8000/metrics | grep -E 'num_requests_running|generation_tokens'
# DCGM profiling metrics (if enabled): DCGM_FI_PROF_SM_ACTIVE, DCGM_FI_PROF_DRAM_ACTIVE
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Raise concurrency (clients or `max_num_seqs`) and find the SLO point on the throughput–latency curve.
- Quantization reduces bytes read per token (validate accuracy separately).

## Verify

Throughput–latency curve from the baseline sweep shows throughput rising with batch size.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-high-util-low-throughput.md` and fill it in with the real timeline and evidence.
