# 14 · P/D requests hang or fail at the KV transfer

Concepts and reasoning: [guide scenario 14](https://anderwang.com/k8s-inference-guide/troubleshooting/pd-kv-transfer-stall/)
Alert: None yet; symptoms are client timeouts with prefill done and decode idle.

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Lab 14, with the P/D pair running: block the NIXL side channel between the roles with a NetworkPolicy
that only allows port 8000 into the prefill pod (the VPC CNI enforces NetworkPolicy only when its network
policy agent is enabled; check before relying on this). Revert: delete the NetworkPolicy.

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: block-nixl, namespace: models }
spec:
  podSelector: { matchLabels: { llm-d.ai/role: prefill } }
  policyTypes: [Ingress]
  ingress:
    - ports: [{ port: 8000, protocol: TCP }]
```

## Diagnose

```bash
kubectl -n models logs -l llm-d.ai/role=decode -c routing-proxy --tail=50     # prefill call made? errors?
kubectl -n models logs -l llm-d.ai/role=prefill -c modelserver --tail=50 | grep -i -E "nixl|ucx|kv"
kubectl -n models logs -l llm-d.ai/role=decode -c modelserver --tail=50 | grep -i -E "nixl|ucx|kv|timeout"
kubectl -n models get pods -l llm-d.ai/guide=k8s-inference-pd -o wide            # pod IPs vs side channel host
kubectl -n models get networkpolicy
```

Check in order: both roles Ready; same `--block-size` on both; `VLLM_NIXL_SIDE_CHANNEL_HOST` is the pod IP;
TCP 5600 reachable between the pods; UCX transport chosen (log) matches what the network supports.

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- Open TCP 5600 (and the UCX data ports) between prefill and decode pods.
- Make the two roles' engine flags match (block size, model revision, dtype).
- For production, place each prefill/decode set in one fast network domain (EFA/IB/RoCE) instead of TCP.

## Verify

One request succeeds through `pd-epp:8081`; a short benchmark has zero errors; decode log shows KV received.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-pd-kv-transfer-stall.md` and fill it in with the real timeline and evidence.
