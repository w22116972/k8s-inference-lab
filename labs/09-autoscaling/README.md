# Lab 09 · Autoscaling

**Deliverable:** Load → pods → nodes → ready.
**Hardware:** 2 GPU nodes
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/e-autoscaling-cost/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Set `targetConcurrencyPerReplica` from lab 07 and `maxReplicas: 2` for `qwen2-5-1-5b`.
2. Step load from the bench pod (e.g. concurrency 4 → 32 → 4 with `--request-rate` or a long `--num-prompts`).
3. Watch the chain:
   ```bash
   kubectl -n models get scaledobject,hpa,pods -w
   kubectl get nodeclaims -w
   ```
4. For the new pod, break down the cold start:
   ```bash
   scripts/cold-start-timeline.sh models <new-pod>
   ```
5. Stop the load and confirm scale-down only after the stabilization window.

## Evidence to keep

- [ ] Timeline: queue rises → replicas → NodeClaim → Ready
- [ ] Cold-start stages (seconds)
- [ ] Scale-down time and no flapping

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
