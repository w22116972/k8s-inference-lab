# Lab 16 · MoE and expert parallelism

**Deliverable:** one MoE model (Qwen3-30B-A3B-Instruct-2507, FP8) on 4× L4 in three layouts: TP=4,
TP=4 + EP, DP=4 + EP, same workload.
**Hardware:** g6.12xlarge (4× L4, PCIe), On-demand
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/i-parallelism-quantization/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Background numbers (from the model config, not measured)

- 30.5B parameters in total, 3.3B active per token: 128 experts per MoE layer, 8 chosen per token.
- FP8 weights ≈ 31 GB: does not fit one 24 GB L4, fits four (≈ 8 GB each with TP=4).
- KV cache per token (BF16): 2 × 48 layers × 4 KV heads × 128 × 2 bytes = 98,304 bytes.

## Steps

1. Deploy one layout at a time:
   ```bash
   helm upgrade --install qwen3-30b-a3b-tp4 charts/vllm-model -n models \
     -f environments/dev/values/vllm-common.yaml -f environments/dev/values/models/qwen3-30b-a3b-fp8-tp4.yaml
   kubectl -n models logs deploy/qwen3-30b-a3b-tp4 | grep -i -E "expert|parallel|fp8|KV cache|maximum concurrency"
   ```
   If startup fails with an unsupported block-FP8 MoE kernel on this GPU, switch all three values files to the
   BF16 checkpoint named in their header comment and note it in the result.
2. Benchmark it, uninstall, repeat with `qwen3-30b-a3b-fp8-tp4-ep.yaml` and `qwen3-30b-a3b-fp8-dp4-ep.yaml`:
   ```bash
   benchmarks/run-bench.sh qwen3-30b-a3b-tp4 Qwen/Qwen3-30B-A3B-Instruct-2507-FP8 benchmarks/workloads/baseline.env moe-tp4
   helm uninstall qwen3-30b-a3b-tp4 -n models
   ```
3. Record `nvidia-smi topo -m` and per-GPU memory during each run (`kubectl -n models exec deploy/<name> -- nvidia-smi`).
4. Clean up: uninstall the last release; the node goes away after `consolidateAfter`.

## What to explain

- TP splits every expert across the 4 GPUs (all-reduce after each layer); EP keeps experts whole and sends
  each token to the GPUs holding its 8 experts (all-to-all). DP+EP also replicates attention per GPU, which
  removes attention all-reduces but means each DP rank schedules its own batch.
- On PCIe without NVLink, communication cost is high in every layout; which one wins depends on batch size.
  Compare at low and high concurrency before drawing a conclusion.

## Evidence to keep

- [ ] Table: layout, per-GPU memory, KV cache tokens, p50/p95 TTFT and ITL, throughput, errors
- [ ] `nvidia-smi topo -m`
- [ ] Explanation tied to communication pattern and batch size

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
