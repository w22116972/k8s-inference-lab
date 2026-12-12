# Lab 13 · Inference-aware routing

**Deliverable:** the same two replicas behind a plain Service and behind the llm-d router (Gateway API
Inference Extension InferencePool + endpoint picker), compared on a shared-prefix workload.
**Hardware:** 2× L4 (two g6.xlarge nodes from the `gpu-l4` pool)
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/h-routing-disaggregation/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Versions

| Component | Version |
|---|---|
| Gateway API Inference Extension CRDs | v1.6.2 (`InferencePool` `inference.networking.k8s.io/v1`) |
| llm-d router chart (`llm-d-router-standalone`) | v1.1.0 |
| vLLM | v0.35.0 (charts/vllm-model) |

## Steps

1. Install the InferencePool CRD (cluster-scoped, once):
   ```bash
   kubectl apply -f https://github.com/kubernetes-sigs/gateway-api-inference-extension/releases/download/v1.6.2/v1-manifests.yaml
   kubectl get crd inferencepools.inference.networking.k8s.io
   ```
2. Deploy two replicas of the 1.5B model with the label the pool selects:
   ```bash
   helm upgrade --install qwen2-5-1-5b-routed charts/vllm-model -n models \
     -f environments/dev/values/vllm-common.yaml -f environments/dev/values/models/qwen2-5-1-5b-routed.yaml
   kubectl -n models get pods -l k8s-inference-lab/router=qwen2-5-1-5b -o wide   # two pods, two nodes
   ```
3. Install the router (an Envoy proxy and the endpoint picker in one Deployment, plus the InferencePool):
   ```bash
   helm install routing oci://ghcr.io/llm-d/charts/llm-d-router-standalone --version v1.1.0 \
     -n models -f routing/router-values.yaml
   kubectl -n models get inferencepool routing -o yaml
   ```
4. Baseline: the plain Service spreads requests without looking at them.
   ```bash
   kubectl apply -n models -f benchmarks/bench-pod.yaml
   benchmarks/run-bench.sh qwen2-5-1-5b-routed Qwen/Qwen2.5-1.5B-Instruct benchmarks/workloads/prefix-shared.env routing-service
   ```
5. Same workload through the router:
   ```bash
   BASE_URL=http://routing-epp.models.svc:8081 \
     benchmarks/run-bench.sh qwen2-5-1-5b-routed Qwen/Qwen2.5-1.5B-Instruct benchmarks/workloads/prefix-shared.env routing-epp
   ```
   Restart both vLLM pods between the two runs (`kubectl -n models rollout restart deploy/qwen2-5-1-5b-routed`)
   so the second run does not start with a cache the first one warmed.
6. During each run, watch the **Prefix cache hit rate** panel (Inference dashboard) and the per-pod split:
   ```bash
   kubectl -n models logs deploy/routing-epp -c epp --tail=50     # which endpoint each request went to
   ```
7. Failure test: during a short run, delete one vLLM pod
   (`kubectl -n models delete pod <one of the two>`). The InferencePool follows the label selector, so the
   endpoint picker stops choosing the deleted pod; only requests in flight on it should fail. Record the
   error count and how long the hit rate takes to recover when the replacement pod is Ready.
8. Clean up: `helm uninstall routing qwen2-5-1-5b-routed -n models`.

## What to expect and explain

- With 8 shared 2048-token prefixes and 2 replicas, the Service sends each prefix to both replicas, so each
  replica computes every prefix at least once and keeps evicting. The router keeps a prefix on the replica
  that already has it, so the hit rate and TTFT should improve. If they do not, check the hit-rate panel,
  the EPP log and the `peakPrefillThroughput` note in `routing/router-values.yaml` before concluding.
- Throughput may not change much: this workload is prefill-heavy, and the gain shows up in TTFT.

## Evidence to keep

- [ ] p50/p95 TTFT, throughput and errors: Service vs router, same workload
- [ ] Prefix cache hit rate for both runs (screenshot or query result)
- [ ] EPP log lines showing endpoint choice
- [ ] Failure test: errors and recovery time

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
