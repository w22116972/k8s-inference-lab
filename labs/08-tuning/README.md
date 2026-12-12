# Lab 08 · Tuning

**Deliverable:** Baseline vs tuned results.
**Hardware:** 1 GPU (On-demand)
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/d-performance/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Change **one** parameter in a branch, e.g. `engine.maxNumSeqs` 64 → 128, or `maxNumBatchedTokens`.
2. Re-run the same workload with a new experiment name:
   ```bash
   benchmarks/run-bench.sh qwen2-5-1-5b Qwen/Qwen2.5-1.5B-Instruct benchmarks/workloads/baseline.env max-num-seqs-128
   ```
3. Compare both summaries: is the difference larger than repeat-to-repeat variation? What got worse?
4. (P1) Quantized variant: same comparison with a supported quantized checkpoint; state that accuracy was not evaluated.

## Evidence to keep

- [ ] Both summaries side by side
- [ ] One sentence trade-off (what improved, what got worse)
- [ ] Limitations

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
