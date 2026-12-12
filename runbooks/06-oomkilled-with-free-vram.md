# 06 · Pod OOMKilled while VRAM is free

Concepts and reasoning: [guide scenario 06](https://anderwang.com/k8s-inference-guide/troubleshooting/oomkilled-with-free-vram/)
Alert: `GPUContainerOOMKilled` (observability/rules/alerts.yaml)

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Set `resources.memory: 4Gi` for `qwen2-5-1-5b` (lab branch). Loading weights through host RAM exceeds the cgroup limit.

Revert the values change.

## Diagnose

```bash
kubectl -n models get pod <pod> -o jsonpath='{.status.containerStatuses[0].lastState}'
kubectl -n models top pod <pod> --containers
kubectl -n models exec <pod> -- df -h /dev/shm
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Raise the memory request/limit based on observed peak (`container_memory_working_set_bytes`).
- Size `/dev/shm` (`resources.shmSize`) and include it in the memory limit; TP>1 needs more.

## Verify

No OOMKilled under the same load; peak working set below the limit with headroom.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-oomkilled-with-free-vram.md` and fill it in with the real timeline and evidence.
