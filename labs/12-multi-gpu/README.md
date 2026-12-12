# Lab 12 · Multi-GPU

**Deliverable:** TP=1 vs TP=2 on the same model and workload.
**Hardware:** g6.12xlarge (4× L4), On-demand
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/c-llm-serving/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Check quota for 48 vCPUs of G instances and the budget for a short run.
2. Deploy the TP=2 variant (lab only, then remove it):
   ```bash
   helm upgrade --install qwen2-5-7b-tp2 charts/vllm-model -n models \
     -f environments/dev/values/vllm-common.yaml -f environments/dev/values/models/qwen2-5-7b-tp2.yaml
   kubectl -n models exec deploy/qwen2-5-7b-tp2 -- nvidia-smi topo -m
   ```
3. Benchmark both with the same workload and the same `max_num_seqs`:
   ```bash
   benchmarks/run-bench.sh qwen2-5-7b Qwen/Qwen2.5-7B-Instruct benchmarks/workloads/baseline.env tp1
   benchmarks/run-bench.sh qwen2-5-7b-tp2 Qwen/Qwen2.5-7B-Instruct benchmarks/workloads/baseline.env tp2
   ```
4. Explain the result with the topology (PCIe, no NVLink) and the larger KV cache under TP=2.
5. Clean up: `helm uninstall qwen2-5-7b-tp2 -n models`. If quota or budget did not allow this lab, write "pending" in the results, not an estimate.

## Evidence to keep

- [ ] TP=1 vs TP=2 table at equal workload
- [ ] `nvidia-smi topo -m` output
- [ ] Explanation of the result

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
