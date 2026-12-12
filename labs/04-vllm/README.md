# Lab 04 · vLLM

**Deliverable:** A streaming OpenAI-compatible endpoint.
**Hardware:** 1 GPU
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/c-llm-serving/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Argo CD deploys `qwen2-5-1-5b` from `charts/vllm-model` with `environments/dev/values/models/qwen2-5-1-5b.yaml` (image tag and Hugging Face revision pinned).
2. Watch it start and time it:
   ```bash
   kubectl -n models get pods -w
   kubectl -n models logs deploy/qwen2-5-1-5b -f     # download, load, KV cache capacity, "startup complete"
   ```
3. Stream a response:
   ```bash
   kubectl -n models port-forward svc/qwen2-5-1-5b 8000:8000 &
   scripts/stream-test.sh http://localhost:8000 qwen2-5-1-5b
   ```
4. Find the KV cache capacity vLLM logged at startup and compare it with the guide's VRAM calculator.

## Evidence to keep

- [ ] Streaming output (`data:` lines, `[DONE]`)
- [ ] Pinned image tag and model revision
- [ ] Pod created → Ready time
- [ ] Logged KV cache capacity vs calculator estimate

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
