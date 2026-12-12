#!/usr/bin/env bash
# Lab 02: check the GPU stack layer by layer on every GPU node (read-only).
#   scripts/check-gpu.sh
set -euo pipefail

echo "== GPU nodes (Karpenter label karpenter.k8s.aws/instance-gpu-name)"
kubectl get nodes -l karpenter.k8s.aws/instance-gpu-name \
  -L node.kubernetes.io/instance-type,karpenter.sh/capacity-type,nvidia.com/gpu.product \
  -o wide || true

echo
echo "== allocatable nvidia.com/gpu per node (empty = device plugin not registered)"
kubectl get nodes -l karpenter.k8s.aws/instance-gpu-name \
  -o custom-columns='NODE:.metadata.name,READY:.status.conditions[?(@.type=="Ready")].status,GPU:.status.allocatable.nvidia\.com/gpu'

echo
echo "== GPU Operator pods (driver and toolkit should NOT exist on the EKS NVIDIA AMI)"
kubectl get pods -n gpu-operator -o wide

echo
echo "== ClusterPolicy state"
kubectl get clusterpolicies.nvidia.com -o custom-columns='NAME:.metadata.name,STATE:.status.state' || true

echo
echo "== validator result"
kubectl get pods -n gpu-operator -l app=nvidia-operator-validator \
  -o custom-columns='POD:.metadata.name,NODE:.spec.nodeName,PHASE:.status.phase'

cat <<'EOF'

Next: run nvidia-smi inside a container that requests one GPU:
  kubectl apply -f scripts/gpu-smoke-pod.yaml && kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/gpu-smoke --timeout=15m
  kubectl logs gpu-smoke && kubectl delete pod gpu-smoke
EOF
