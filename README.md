# k8s-inference-lab

Hands-on lab for GPU inference on Kubernetes: one AWS EKS platform with Karpenter GPU nodes, the NVIDIA GPU Operator, two vLLM models behind a gateway, Prometheus/Grafana, KEDA autoscaling, and Terraform/Terragrunt/Helm/Argo CD for everything. Eighteen labs build on it: labs 01–12 cover the platform, 13–18 inference-aware routing, prefill/decode disaggregation, quantization, MoE expert parallelism, DRA/Kueue scheduling, speculative decoding and SGLang.

Concepts, diagrams and interview material are on the companion site, the **[K8s Inference Guide](https://anderwang.com/k8s-inference-guide/)** ([source](https://github.com/w22116972/k8s-inference-guide)).

> **Status: no lab has been run yet.** The code passes static validation (CI), but nothing here has been
> applied to a cluster. Results will appear in [results/](results/) only after they are measured.
> A lab is not production experience.

## Architecture

```mermaid
flowchart LR
  LG[Load generator] --> GW[model-gateway]
  GW --> A[vLLM qwen2-5-1-5b]
  GW --> B[vLLM qwen2-5-7b]
  A --> P[(Prometheus)]
  B --> P
  D[DCGM exporter] --> P
  P --> G[Grafana / alerts]
  P --> K[KEDA]
  K -. pending GPU pods .-> KP[Karpenter]
  KP --> N[GPU nodes g6]
  TF[Terraform / Terragrunt] --> EKS[EKS + Argo CD]
  EKS -. syncs Git .-> A
```

| Layer | Tool | Where |
|---|---|---|
| AWS: VPC, EKS, IAM, Karpenter queue, Argo CD bootstrap | Terraform module + Terragrunt per environment | `infra/modules/eks-gpu-platform`, `environments/<env>/platform` |
| Platform: NodePools, GPU Operator, monitoring, KEDA | Helm, synced by Argo CD | `charts/gpu-nodepools`, `platform/*/values.yaml`, `gitops/<env>/` |
| Models: one release per model | Helm chart + layered values, synced by Argo CD | `charts/vllm-model`, `environments/<env>/values/` |
| Observability | Dashboards (generated), PrometheusRules | `observability/` |
| Experiments | vLLM bench wrapper, summarizer | `benchmarks/` |
| Operations | Runbooks, RCA template, helper scripts | `runbooks/`, `scripts/` |

## Pinned versions (checked 2026-12)

| Component | Version |
|---|---|
| Terraform / Terragrunt | ≥ 1.10 (CI 1.17.3) / 1.2.4 |
| AWS provider / Helm provider | ~> 6.75 / ~> 3.3 |
| terraform-aws-modules eks / vpc | 21.30.2 / 6.9.0 |
| EKS Kubernetes | 1.36 |
| Karpenter | 1.15.4 |
| NVIDIA GPU Operator | v26.7.3 |
| vLLM | v0.35.0 (`vllm/vllm-openai`) |
| kube-prometheus-stack / KEDA / Argo CD chart | 96.2.1 / 2.21.1 / 10.20.9 |
| Models | Qwen2.5-1.5B-Instruct @ `989aa79`, Qwen2.5-7B-Instruct @ `a09a354` (Apache-2.0, not gated) |

## Before you spend money

- GPU instances bill by the hour, and the EKS control plane and NAT gateway bill while the environment exists. Check current prices for your region; nothing here assumes a price.
- Check GPU quota (EC2 "Running On-Demand G and VT instances", in vCPUs; Spot has its own quota) and instance offerings in your AZs.
- Prepare charts, scripts and dashboards locally first (`make validate`), then create GPU capacity only for the lab you are running. Use On-demand for benchmarks; a Spot interruption invalidates them.
- Use your own account or an authorized dev/staging environment. The GPU Operator installs cluster-scoped resources and privileged node components.

## Bootstrap

```bash
# 0. Tools: aws CLI (logged in), terraform >= 1.10, terragrunt, kubectl, helm, jq
# 1. State bucket (once per account)
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
aws s3api create-bucket --bucket k8s-inference-lab-tfstate-$ACCOUNT --region us-west-2 \
  --create-bucket-configuration LocationConstraint=us-west-2
aws s3api put-bucket-versioning --bucket k8s-inference-lab-tfstate-$ACCOUNT --versioning-configuration Status=Enabled

# 2. Platform (VPC, EKS, Karpenter, Argo CD with the root Application)
cd environments/dev/platform
terragrunt apply
aws eks update-kubeconfig --name k8s-inference-dev --region us-west-2

# 3. Argo CD syncs gitops/dev: NodePools, GPU Operator, monitoring, KEDA, dashboards, models
kubectl -n argocd get applications
```

Argo CD tracks `main` of this repository. To experiment, push a branch and point `gitops_revision` (Terraform input) or a single Application's `targetRevision` at it.

## Tear down

```bash
kubectl -n argocd delete application root --wait   # removes models and NodePools; Karpenter deletes GPU nodes
kubectl get nodeclaims                              # wait until empty
cd environments/dev/platform && terragrunt destroy
```

Check the EC2 console for leftover GPU instances and EBS volumes (model cache PVCs) afterwards.

## Labs

See [labs/](labs/). Each lab lists its steps and the evidence to keep.

## Validate

```bash
make validate   # terraform fmt, helm lint/render (+kubeconform), kustomize, promtool, python tests, shellcheck
```

CI (`.github/workflows/validate.yml`) runs the same checks plus `terraform validate` and Terragrunt formatting, without any cloud credentials.

Instructions for AI agents are in [AGENTS.md](AGENTS.md).
