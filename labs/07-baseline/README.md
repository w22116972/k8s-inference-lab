# Lab 07 · Baseline benchmark

**Deliverable:** A repeatable load test with raw data.
**Hardware:** 1 GPU (On-demand)
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/d-performance/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Start the benchmark client pod:
   ```bash
   kubectl apply -n models -f benchmarks/bench-pod.yaml
   ```
2. Run the baseline sweep (concurrency 1/8/16/32, 3 repeats, warm-up first):
   ```bash
   benchmarks/run-bench.sh qwen2-5-1-5b Qwen/Qwen2.5-1.5B-Instruct benchmarks/workloads/baseline.env baseline
   python3 benchmarks/summarize.py results/raw/<date>-baseline
   ```
3. Pick the highest concurrency that meets your SLO; that is `targetConcurrencyPerReplica` for lab 09.
4. Write `results/<date>-baseline.md` from `results/TEMPLATE.md`.

## Evidence to keep

- [ ] Raw JSON + metadata.txt
- [ ] Summary table (median and range)
- [ ] Chosen SLO concurrency with reasoning

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
