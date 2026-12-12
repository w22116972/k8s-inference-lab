# 01 · GPU node Ready but no allocatable GPU

Concepts and reasoning: [guide scenario 01](https://anderwang.com/k8s-inference-guide/troubleshooting/no-allocatable-gpu/)
Alert: `GPUNodeWithoutAllocatableGPU` (observability/rules/alerts.yaml)

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Disable the device plugin on one GPU node:

```bash
kubectl label node <gpu-node> nvidia.com/gpu.deploy.device-plugin=false --overwrite
```

Revert:

```bash
kubectl label node <gpu-node> nvidia.com/gpu.deploy.device-plugin=true --overwrite
```

## Diagnose

```bash
kubectl describe node <node> | grep -A10 Allocatable
kubectl get pods -n gpu-operator -o wide --field-selector spec.nodeName=<node>
kubectl logs -n gpu-operator -l app=nvidia-operator-validator -c driver-validation --tail=50
kubectl logs -n gpu-operator -l app=nvidia-device-plugin-daemonset --tail=50
kubectl get node <node> --show-labels | tr , '\n' | grep nvidia.com
scripts/check-gpu.sh
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Device plugin not scheduled: check the `nvidia.com/gpu.deploy.*` labels and tolerations.
- Driver validation stuck on the EKS NVIDIA AMI: make sure `driver.enabled=false` and `toolkit.enabled=false` in `platform/gpu-operator/values.yaml`, then delete the stuck validator pod.

## Verify

Allocatable shows `nvidia.com/gpu`; `scripts/gpu-smoke-pod.yaml` completes and prints nvidia-smi.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-no-allocatable-gpu.md` and fill it in with the real timeline and evidence.
