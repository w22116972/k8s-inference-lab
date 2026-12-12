# Labs

Twelve labs on one platform. Concepts for each lab are on the [K8s Inference Guide](https://anderwang.com/k8s-inference-guide/labs/).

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
