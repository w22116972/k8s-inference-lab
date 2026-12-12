# 09 · Multi-GPU slower than single GPU

Concepts and reasoning: [guide scenario 09](https://anderwang.com/k8s-inference-guide/troubleshooting/multi-gpu-slower/)
Alert: None yet; see the guide's signal for this scenario.

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Lab 12: benchmark `qwen2-5-7b` (TP=1) and `qwen2-5-7b-tp2` (TP=2 on g6.12xlarge, PCIe) with the same workload.

## Diagnose

```bash
kubectl -n models exec deploy/qwen2-5-7b-tp2 -- nvidia-smi topo -m      # NV# = NVLink, PHB/PXB/SYS = PCIe
# add NCCL_DEBUG=INFO via engine.extraArgs/env in a lab branch to see the transport
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- If the model fits on one GPU, prefer TP=1 replicas (data parallel) for throughput.
- Use TP when the model does not fit, or to cut single-request latency with NVLink.

## Verify

Table comparing TP=1×2 replicas vs TP=2×1 replica at equal workload, with `nvidia-smi topo -m` attached.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-multi-gpu-slower.md` and fill it in with the real timeline and evidence.
