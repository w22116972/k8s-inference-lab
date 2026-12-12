# 11 · Autoscaling oscillates

Concepts and reasoning: [guide scenario 11](https://anderwang.com/k8s-inference-guide/troubleshooting/scaling-oscillation/)
Alert: None yet; see the guide's signal for this scenario.

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Set `autoscaling.scaleDownStabilizationSeconds: 30` and `targetConcurrencyPerReplica: 2`, then run a step load. Replicas flap and new pods are removed before they are Ready. Revert afterwards.

## Diagnose

```bash
kubectl -n models get hpa -w
kubectl -n models describe scaledobject qwen2-5-1-5b
kubectl -n models get events --sort-by=.lastTimestamp | grep -i scaled
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Scale on running + waiting per replica, with the target from a benchmark at the SLO.
- Scale-down stabilization longer than the measured cold start; scale up fast, down slowly.
- Keep `minReplicas` as warm capacity.

## Verify

Step load (4 → 16 → 32 → 4 concurrency): replicas move in one direction per phase; graph replicas, nodes and p95 TTFT.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-scaling-oscillation.md` and fill it in with the real timeline and evidence.
