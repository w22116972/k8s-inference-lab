# Lab 17 · DRA and Kueue

**Deliverable:** (A) a Pod that gets its GPU from a DRA ResourceClaim selected by attributes; (B) GPU batch
Jobs held by a Kueue quota so that the third Job waits without creating Pods or nodes.
**Hardware:** 1 L4 for part A (`gpu-l4-dra` pool), up to 2 L4 for part B (`gpu-l4` pool)
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/j-gpu-scheduling/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Versions

| Component | Version |
|---|---|
| Kubernetes (EKS) | 1.36 (DRA `resource.k8s.io/v1` needs 1.34+) |
| NVIDIA DRA driver chart | 0.5.1 |
| Karpenter | 1.15.4, `settings.enableDRA` (alpha) |
| Kueue | 0.21.1 (`kueue.x-k8s.io/v1beta2`) |

## Part A · DRA

1. Let Karpenter size nodes from pending ResourceClaims: set `karpenter_enable_dra = true` in
   `environments/dev/platform/terragrunt.hcl` inputs and apply (alpha feature: lab only). The `gpu-l4-dra`
   pool already exists in `environments/dev/values/gpu-nodepools.yaml`, with the device plugin turned off.
2. Install the driver and the claim templates:
   ```bash
   helm install dra-driver-nvidia-gpu oci://registry.k8s.io/dra-driver-nvidia/charts/dra-driver-nvidia-gpu \
     --version 0.5.1 -n dra-driver-nvidia-gpu --create-namespace -f scheduling/dra/driver-values.yaml
   kubectl get deviceclass
   kubectl apply -n default -f scheduling/dra/resourceclaimtemplates.yaml
   ```
3. Create the Pod and watch Karpenter, the claim and the device:
   ```bash
   kubectl apply -n default -f scheduling/dra/gpu-claim-pod.yaml
   kubectl get nodeclaims -w                          # a gpu-l4-dra node appears
   kubectl get resourceslices -o yaml | head -80      # attributes the driver publishes for the L4
   kubectl get resourceclaims -n default
   kubectl logs -n default dra-smoke
   ```
   If the `one-l4` selector never matches, compare its CEL expression with the attribute names in the
   ResourceSlice and fix it; then use `one-gpu` to separate a selector problem from a driver problem.
4. Confirm isolation from the device plugin: `kubectl get node -l k8s-inference-lab/pool=gpu-l4-dra -o
   jsonpath='{..allocatable}'` shows no `nvidia.com/gpu`, and no device-plugin Pod runs on that node.
5. Clean up: `kubectl delete pod dra-smoke -n default`; set `karpenter_enable_dra` back to false.

## Part B · Kueue

1. Install Kueue and the queues:
   ```bash
   helm install kueue oci://registry.k8s.io/kueue/charts/kueue --version 0.21.1 \
     -n kueue-system --create-namespace --wait --timeout 300s
   kubectl apply -f scheduling/kueue/queues.yaml
   ```
2. Submit three one-GPU Jobs against a two-GPU quota:
   ```bash
   for i in 1 2 3; do kubectl create -f scheduling/kueue/offline-batch-job.yaml; done
   kubectl -n batch get workloads,jobs,pods
   kubectl get clusterqueue gpu-batch -o jsonpath='{.status}' ; echo
   ```
   Expected: two Workloads admitted (Jobs un-suspended, Pods created, Karpenter adds nodes), one pending with
   no Pod. When one Job finishes, the third is admitted.
3. Record the timeline (`kubectl -n batch get events --sort-by=.lastTimestamp`) and the vLLM throughput each
   Job printed (`kubectl -n batch logs job/<name>`).
4. Clean up: `kubectl delete -f scheduling/kueue/queues.yaml` (also deletes the batch namespace and its Jobs),
   then `helm uninstall kueue -n kueue-system`.

## Evidence to keep

- [ ] ResourceSlice attributes, the allocated ResourceClaim and the Pod's `nvidia-smi` output
- [ ] Node allocatable on the DRA pool (no `nvidia.com/gpu`)
- [ ] Kueue: Workload states over time, showing one Job waiting without a Pod or node
- [ ] One sentence each: what DRA changes compared with the device plugin; why serving stays outside Kueue

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
