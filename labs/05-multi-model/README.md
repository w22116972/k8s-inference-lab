# Lab 05 · Multi-model

**Deliverable:** Two endpoints, deployed independently.
**Hardware:** 1–2 GPUs
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/c-llm-serving/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Argo CD deploys `qwen2-5-7b` and `model-gateway` too. Each model is its own Application and Helm release.
2. Through the gateway:
   ```bash
   kubectl -n models port-forward svc/model-gateway 8080:80 &
   scripts/stream-test.sh http://localhost:8080/qwen2-5-1-5b qwen2-5-1-5b
   scripts/stream-test.sh http://localhost:8080/qwen2-5-7b qwen2-5-7b
   ```
3. Independent change: edit only `environments/dev/values/models/qwen2-5-7b.yaml` (e.g. `maxNumSeqs`), merge, and show that the 1.5B pods were not restarted:
   ```bash
   kubectl -n models get pods -L app.kubernetes.io/instance -o wide
   ```
4. Rollback: `git revert` that commit and watch Argo CD sync back.

## Evidence to keep

- [ ] Two Helm releases with different values
- [ ] Path routing to both models
- [ ] Changing one model does not restart the other
- [ ] Revert → Argo CD sync back

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
