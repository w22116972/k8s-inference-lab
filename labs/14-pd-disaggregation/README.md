# Lab 14 · Prefill/decode disaggregation

**Deliverable:** Qwen2.5-7B served as one prefill pod + one decode pod (llm-d DisaggregatedSet, KV cache
moved with NIXL), compared with two ordinary replicas on the same 2 GPUs.
**Hardware:** g6.12xlarge (4× L4, PCIe, no RDMA), On-demand. Uses 2 of the 4 GPUs.
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/h-routing-disaggregation/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

> **Expectation management.** Production P/D runs on RDMA fabrics (EFA, InfiniBand, RoCE) with large models.
> Here the KV cache travels over TCP between two L4s, so P/D may well be *slower* than two plain replicas.
> The goal is to see the mechanics, the failure modes and how to measure them, not to reproduce published gains.

## Versions

| Component | Version |
|---|---|
| LeaderWorkerSet (with DisaggregatedSet) | 1.1.0 |
| Gateway API Inference Extension CRDs | v1.6.2 |
| llm-d router chart / disagg sidecar | v1.1.0 |
| vLLM | v0.34.0 (the version llm-d v1.1.0 was tested with; use it for both P/D and the baseline) |

## Steps

1. Check quota for 48 vCPUs of G instances. Install LeaderWorkerSet with the DisaggregatedSet API:
   ```bash
   helm upgrade --install lws oci://registry.k8s.io/lws/charts/lws --version=1.1.0 \
     --namespace lws-system --create-namespace --set enableDisaggregatedSet=true --wait --timeout 300s
   kubectl get crd disaggregatedsets.disaggregatedset.x-k8s.io
   ```
   If lab 13 was not run, install the InferencePool CRD from its step 1.
2. Deploy the P/D pair and its router:
   ```bash
   kubectl apply -n models -k disaggregation/
   helm install pd oci://ghcr.io/llm-d/charts/llm-d-router-standalone --version v1.1.0 \
     -n models -f disaggregation/router-values.yaml
   kubectl -n models get pods -l llm-d.ai/guide=k8s-inference-pd -L llm-d.ai/role -o wide
   ```
3. Send one request and follow it through the decode pod's sidecar and both vLLM logs:
   ```bash
   kubectl -n models run curl --rm -it --image=curlimages/curl:8.17.0 --restart=Never -- \
     curl -s http://pd-epp.models.svc:8081/v1/chat/completions -H 'Content-Type: application/json' \
     -d '{"model":"qwen2-5-7b-pd","max_tokens":32,"messages":[{"role":"user","content":"Hello"}]}'
   kubectl -n models logs -l llm-d.ai/role=decode -c routing-proxy --tail=20
   kubectl -n models logs -l llm-d.ai/role=prefill -c modelserver --tail=20 | grep -i -E "nixl|kv"
   ```
4. Benchmark P/D (both input shapes in the workload file, then the decode-heavy shape):
   ```bash
   BASE_URL=http://pd-epp.models.svc:8081 DEPLOY=none \
     benchmarks/run-bench.sh qwen2-5-7b-pd Qwen/Qwen2.5-7B-Instruct benchmarks/workloads/pd-long-prompt.env pd
   BASE_URL=http://pd-epp.models.svc:8081 DEPLOY=none INPUT_LEN=512 OUTPUT_LEN=512 \
     benchmarks/run-bench.sh qwen2-5-7b-pd Qwen/Qwen2.5-7B-Instruct benchmarks/workloads/pd-long-prompt.env pd-decode-heavy
   ```
5. Remove the P/D pair, then run the baseline: two aggregated replicas on the same node type and vLLM version.
   ```bash
   helm uninstall pd -n models && kubectl delete -n models -k disaggregation/
   helm upgrade --install qwen2-5-7b-agg charts/vllm-model -n models \
     -f environments/dev/values/vllm-common.yaml -f environments/dev/values/models/qwen2-5-7b.yaml \
     --set model.servedName=qwen2-5-7b-agg --set image.tag=v0.34.0 --set replicas=2 --set modelCache.enabled=false \
     --set 'nodeSelection.pools={gpu-l4-multi}' --set 'nodeSelection.capacityTypes={on-demand}'
   benchmarks/run-bench.sh qwen2-5-7b-agg Qwen/Qwen2.5-7B-Instruct benchmarks/workloads/pd-long-prompt.env agg
   INPUT_LEN=512 OUTPUT_LEN=512 benchmarks/run-bench.sh qwen2-5-7b-agg Qwen/Qwen2.5-7B-Instruct benchmarks/workloads/pd-long-prompt.env agg-decode-heavy
   ```
6. Clean up: `helm uninstall qwen2-5-7b-agg -n models`; optionally `helm uninstall lws -n lws-system`.

## What to look at

- **TTFT** includes the KV transfer under P/D. **ITL** is where P/D should help: decode steps no longer wait
  behind long prefills. Report both, per input shape.
- If requests hang or fail: NIXL side channel (TCP 5600 between pods), `VLLM_NIXL_SIDE_CHANNEL_HOST`,
  mismatched `--block-size`, or the decode pod's sidecar not reaching the prefill pod. See runbook 14.
- Explain the result with bandwidth: KV per token for this model is 57,344 bytes (guide chapter A), so a
  3,072-token prompt moves about 176 MB per request.

## Evidence to keep

- [ ] Pod list showing prefill/decode roles and placement
- [ ] Logs of one request through sidecar → prefill → decode
- [ ] P/D vs aggregated: p50/p95 TTFT and ITL, throughput, errors, both input shapes
- [ ] Explanation of the result (network, model size, input/output ratio)

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
