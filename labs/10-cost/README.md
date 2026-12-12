# Lab 10 · Cost

**Deliverable:** SLO-constrained cost per token.
**Hardware:** Reuses lab 07/08 data
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/e-autoscaling-cost/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Look up the current On-demand price of the instance type (note source and date).
2. Cost at the SLO concurrency:
   ```bash
   python3 benchmarks/summarize.py results/raw/<date>-baseline --price-per-hour <USD>
   ```
3. Repeat for the tuned configuration (lab 08) and compare only rows that meet the SLO.
4. Add the platform view: the cost dashboard's per-hour cost includes idle time; explain the difference from the benchmark number.

## Evidence to keep

- [ ] GPU-only cost per million output tokens at the SLO point
- [ ] Max throughput within the SLO
- [ ] Price source and date; what is excluded

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
