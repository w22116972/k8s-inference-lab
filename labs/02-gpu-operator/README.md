# Lab 02 · GPU Operator

**Deliverable:** A validated host and container GPU stack.
**Hardware:** 1 GPU
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/b-k8s-gpu/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Confirm the GPU Operator values match the AMI (no driver, no toolkit): `platform/gpu-operator/values.yaml`.
2. With a GPU node up (lab 01), check every layer:
   ```bash
   scripts/check-gpu.sh
   ```
3. Run `nvidia-smi` in a container that requests one GPU:
   ```bash
   kubectl apply -f scripts/gpu-smoke-pod.yaml
   kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/gpu-smoke --timeout=15m
   kubectl logs gpu-smoke
   ```
4. Write down the driver version and the "CUDA Version" from nvidia-smi, and compare it with the CUDA version of the vLLM image you will use.
5. Reproduce [runbook 01](../../runbooks/01-no-allocatable-gpu.md) once and write a short troubleshooting note.

## Evidence to keep

- [ ] ClusterPolicy `ready`, validator Succeeded
- [ ] `nvidia.com/gpu` in node allocatable
- [ ] nvidia-smi output from the container (driver + max CUDA version)
- [ ] One troubleshooting note

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
