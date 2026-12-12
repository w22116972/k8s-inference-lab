# Lab 01 · GPU provisioning

**Deliverable:** Karpenter creates a GPU node on demand and removes it when idle.
**Hardware:** 1 GPU (g6.xlarge)
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/b-k8s-gpu/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Bring up the platform (once): see the root README "Bootstrap" and run `terragrunt apply` in `environments/dev/platform`.
2. Confirm Argo CD synced `gpu-nodepools` and the NodePools exist:
   ```bash
   kubectl get ec2nodeclass,nodepool
   ```
3. Check quota and offerings before the first launch:
   ```bash
   aws ec2 describe-instance-type-offerings --location-type availability-zone --filters Name=instance-type,Values=g6.xlarge --region us-west-2
   aws service-quotas get-service-quota --service-code ec2 --quota-code L-DB2E81BA
   ```
4. Create demand and watch Karpenter react:
   ```bash
   kubectl apply -f scripts/gpu-smoke-pod.yaml
   kubectl get nodeclaims -w            # Launched -> Registered -> Initialized
   kubectl get node -l karpenter.k8s.aws/instance-gpu-name --show-labels
   ```
5. Delete the pod and watch the node go away after `consolidateAfter` (10m):
   ```bash
   kubectl delete pod gpu-smoke && kubectl get nodeclaims -w
   ```

## Evidence to keep

- [ ] NodeClaim timestamps: created → Ready (seconds)
- [ ] Node labels and the `nvidia.com/gpu=true:NoSchedule` taint
- [ ] Node removed after the pod was deleted (time)

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
