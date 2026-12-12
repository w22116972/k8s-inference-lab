# Lab 03 · Scheduling

**Deliverable:** GPU allocation and isolation; optional time-slicing.
**Hardware:** 1 GPU
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/b-k8s-gpu/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Without a toleration a pod never lands on a GPU node:
   ```bash
   kubectl run plain --image=busybox:1.37 --restart=Never -- sleep 60
   kubectl get pod plain -o wide      # on a system node
   ```
2. GPU type selection: the vLLM chart requires `karpenter.k8s.aws/instance-gpu-name In [l4]` and a NodePool label. Change `nodeSelection.gpuNames` to a type your NodePools cannot provide and read the scheduler and Karpenter messages.
3. Quota per namespace:
   ```bash
   kubectl create namespace team-a
   kubectl create quota gpu --hard=requests.nvidia.com/gpu=1 -n team-a
   ```
   Two one-GPU pods in `team-a`: the second is rejected at admission.
4. Optional, time-slicing (P1): configure the device plugin's time-slicing ConfigMap as in the GPU Operator docs, then compare allocatable before and after. Time-slicing has no memory isolation: show that two pods can OOM each other.

## Evidence to keep

- [ ] Pod placement with and without toleration
- [ ] Scheduler / Karpenter message for an impossible GPU type
- [ ] Quota rejection message
- [ ] (optional) allocatable before/after time-slicing

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
