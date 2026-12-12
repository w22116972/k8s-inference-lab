# 12 · Spot interruption

Concepts and reasoning: [guide scenario 12](https://anderwang.com/k8s-inference-guide/troubleshooting/spot-interruption/)
Alert: None yet; see the guide's signal for this scenario.

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Simulate with a drain of the GPU node running a model (a real interruption can be simulated with AWS FIS on a lab account):

```bash
kubectl drain <gpu-node> --ignore-daemonsets --delete-emptydir-data
```

Revert: `kubectl uncordon <gpu-node>` (Karpenter may already have replaced it).

## Diagnose

```bash
kubectl get events -A --sort-by=.lastTimestamp | grep -iE 'interrupt|evict|drain'
kubectl logs -n kube-system deploy/karpenter --tail=200 | grep -iE 'interrupt|disrupt'
kubectl get pdb -A
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Interruption queue configured (done by the Terraform module); NodePool allows several instance types/AZs.
- On-demand floor for latency-sensitive models; Spot for extra capacity.
- PDB plus enough `terminationGracePeriodSeconds` for in-flight streams.

## Verify

Error rate and recovery time during the drain recorded and within the agreed limit.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-spot-interruption.md` and fill it in with the real timeline and evidence.
