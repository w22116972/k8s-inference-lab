# 13 · Prefix cache hit rate drops after scaling out

Concepts and reasoning: [guide scenario 13](https://anderwang.com/k8s-inference-guide/troubleshooting/prefix-cache-hit-drop/)
Alert: None yet; watch the Inference dashboard's "Prefix cache hit rate" panel.

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Lab 13: run `benchmarks/workloads/prefix-shared.env` against `qwen2-5-1-5b-routed` with `replicas: 1`
through its plain Service, then `helm upgrade ... --set replicas=2` and run it again through the Service.
Revert: `helm upgrade ... --set replicas=1`, or keep two replicas and route through `routing-epp:8081` (lab 13).

## Diagnose

```bash
# hit rate per pod: hits / queries over the run
kubectl -n models get pods -l k8s-inference-lab/router=qwen2-5-1-5b -o name | while read -r p; do
  kubectl -n models exec "$p" -- curl -s localhost:8000/metrics | grep -E '^vllm:prefix_cache_(hits|queries)_total'
done
kubectl -n models get svc qwen2-5-1-5b-routed -o jsonpath='{.spec.sessionAffinity}'; echo   # None = no affinity
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Route by prefix: an InferencePool with the llm-d endpoint picker (prefix-cache affinity + load scoring).
- Do not use Service `sessionAffinity: ClientIP` as a substitute: one client IP (a gateway, a batch job) then
  pins all its traffic to one replica regardless of load.
- If the prefixes are larger than one replica's KV cache, affinity cannot help; that is a capacity problem.

## Verify

Same workload, same replica count: hit rate and p50/p95 TTFT through the Service vs through the router.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-prefix-cache-hit-drop.md` and fill it in with the real timeline and evidence.
