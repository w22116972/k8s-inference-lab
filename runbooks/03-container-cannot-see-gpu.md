# 03 · Host GPU works, container cannot see it

Concepts and reasoning: [guide scenario 03](https://anderwang.com/k8s-inference-guide/troubleshooting/container-cannot-see-gpu/)
Alert: None yet; see the guide's signal for this scenario.

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Run the smoke pod without the GPU request (delete the `resources.limits` block). The container starts but `nvidia-smi` fails because no device was allocated or injected.

## Diagnose

```bash
kubectl get pod <pod> -o jsonpath='{.spec.containers[*].resources}'
kubectl exec <pod> -- env | grep -E 'NVIDIA_VISIBLE_DEVICES|CUDA'
kubectl get runtimeclass
kubectl exec <pod> -- nvidia-smi      # CUDA Version = maximum supported by the driver
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Add `resources.limits.nvidia.com/gpu`.
- If the cluster needs it, set `runtimeClassName: nvidia`.
- Use an image whose CUDA runtime is not newer than the driver supports.

## Verify

`nvidia-smi` inside the pod lists the GPU; vLLM starts.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-container-cannot-see-gpu.md` and fill it in with the real timeline and evidence.
