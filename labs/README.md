# Labs

Eighteen labs on one platform. Concepts for each lab are on the [K8s Inference Guide](https://anderwang.com/k8s-inference-guide/labs/).

| Lab | Deliverable | Hardware |
|---|---|---|
| [01 GPU provisioning](01-gpu-provisioning/) | Karpenter creates a GPU node on demand and removes it when idle. | 1 GPU (g6.xlarge) |
| [02 GPU Operator](02-gpu-operator/) | A validated host and container GPU stack. | 1 GPU |
| [03 Scheduling](03-scheduling/) | GPU allocation and isolation; optional time-slicing. | 1 GPU |
| [04 vLLM](04-vllm/) | A streaming OpenAI-compatible endpoint. | 1 GPU |
| [05 Multi-model](05-multi-model/) | Two endpoints, deployed independently. | 1–2 GPUs |
| [06 Monitoring](06-monitoring/) | Grafana dashboards and alerts. | 1 GPU |
| [07 Baseline benchmark](07-baseline/) | A repeatable load test with raw data. | 1 GPU (On-demand) |
| [08 Tuning](08-tuning/) | Baseline vs tuned results. | 1 GPU (On-demand) |
| [09 Autoscaling](09-autoscaling/) | Load → pods → nodes → ready. | 2 GPU nodes |
| [10 Cost](10-cost/) | SLO-constrained cost per token. | Reuses lab 07/08 data |
| [11 Reliability](11-reliability/) | Controlled faults, RCA and runbooks. | 1 GPU |
| [12 Multi-GPU](12-multi-gpu/) | TP=1 vs TP=2 on the same model and workload. | g6.12xlarge (4× L4), On-demand |
| [13 Inference routing](13-inference-routing/) | Service vs llm-d router (InferencePool + endpoint picker) on a shared-prefix workload. | 2 GPUs |
| [14 P/D disaggregation](14-pd-disaggregation/) | One prefill + one decode pod with NIXL KV transfer vs two plain replicas. | g6.12xlarge (2 of 4 L4), On-demand |
| [15 Quantization](15-quantization/) | BF16 vs FP8 vs AWQ INT4 on one L4. | 1 GPU |
| [16 MoE expert parallel](16-moe-expert-parallel/) | Qwen3-30B-A3B in TP=4, TP=4+EP and DP=4+EP. | g6.12xlarge (4× L4), On-demand |
| [17 DRA and Kueue](17-dra-kueue/) | A GPU from a ResourceClaim; batch Jobs held by a GPU quota. | 1–2 GPUs |
| [18 Spec decoding and engines](18-spec-decoding-engines/) | Speculative decoding across concurrency; SGLang vs vLLM. | 1 GPU |
