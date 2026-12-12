# 10 · Node Ready, service not Ready

Concepts and reasoning: [guide scenario 10](https://anderwang.com/k8s-inference-guide/troubleshooting/node-ready-service-not-ready/)
Alert: None yet; see the guide's signal for this scenario.

> Reproduce only in your own lab cluster. Never inject faults into shared or production workloads.

## Reproduce (lab only)

Set `probes.startup.failureThreshold: 3` (30 s) and delete the model cache PVC so the model downloads again. The container is killed before loading finishes (CrashLoopBackOff). Revert the values.

## Diagnose

```bash
kubectl -n models describe pod <pod> | sed -n '/Events/,$p'
kubectl -n models logs <pod> -f
scripts/cold-start-timeline.sh models <pod>
```

Write down what you **observed** (command output), what you **infer**, and what is **confirmed**, separately.

## Fix

- startupProbe `failureThreshold × periodSeconds` covers worst-case download + load.
- Keep the model cache on a PVC (or S3); keep the image on a large root volume; pin the revision.

## Verify

Every cold-start stage measured and recorded (lab 09); restarts stay at 0.

## Record

Copy [rca-template.md](rca-template.md) to `results/rca/<date>-node-ready-service-not-ready.md` and fill it in with the real timeline and evidence.
