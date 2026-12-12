# Lab 11 · Reliability

**Deliverable:** Controlled faults, RCA and runbooks.
**Hardware:** 1 GPU
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/f-observability/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Pick at least 3 core cases (full scope: 6) from `runbooks/`: 01, 02, 03, 04, 06, 10 are the core set.
2. For each: reproduce (lab only), diagnose, fix, verify, following the runbook.
3. Write an RCA per case from `runbooks/rca-template.md` into `results/rca/`.

## Evidence to keep

- [ ] 3 (or 6) RCAs with real timelines
- [ ] Which alert fired, or why none did
- [ ] Runbook corrections you made

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
