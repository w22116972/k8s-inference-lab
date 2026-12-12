# 02 · GPU pod stays Pending

Concepts and reasoning: [guide scenario 02](https://anderwang.com/k8s-inference-guide/troubleshooting/gpu-pod-pending/)
Alert: `GPUPodPendingTooLong` (observability/rules/alerts.yaml)

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Any of these (one at a time):

- Remove the toleration from a copy of the smoke pod and apply it.
- Lower the NodePool limit: set `gpuLimit: 0` for `gpu-l4` in a branch synced to the lab cluster.
- Request an instance family your account has no quota for.

Revert by restoring the original manifest or values.

## Diagnose

```bash
kubectl describe pod <pod> | sed -n '/Events/,$p'
kubectl get nodeclaims -o wide
kubectl logs -n kube-system deploy/karpenter --tail=200 | grep -iE 'error|insufficient|could not|limit'
kubectl get resourcequota -A
aws service-quotas get-service-quota --service-code ec2 --quota-code L-DB2E81BA   # On-demand G and VT vCPUs
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Scheduling constraint (taint, affinity, quota): fix the pod spec or quota.
- Capacity (NodePool limit, EC2 quota, AZ capacity): raise the limit, request quota, allow more instance families/AZs, allow On-demand as fallback.

## Verify

A NodeClaim becomes Ready and the pod Running; record Pending → Running time.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-gpu-pod-pending.md` and fill it in with the real timeline and evidence.
