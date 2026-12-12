# AGENTS.md — k8s-inference-lab

Instructions for AI coding agents (Claude Code, Codex, Cursor, …) working in this repository.

## Objective
Hands-on infrastructure for GPU inference on AWS EKS, used for eighteen labs (`labs/`). The companion site **k8s-inference-guide** (https://github.com/w22116972/k8s-inference-guide) explains the concepts and links to paths in this repo; when you rename or move a path, update the guide too (it is usually checked out at `../k8s-inference-guide`).

## Non-negotiable rules
- **Nothing here may claim results that were not measured.** `results/` holds only measured data; unmeasured labs say "pending" with the reason. Never write benchmark numbers, prices or timings from estimates or other sources into results, READMEs or values comments.
- **No live cloud actions from an agent.** Do not run `terragrunt apply/destroy`, `kubectl apply/delete`, `helm install`, or any AWS CLI call that creates, changes or deletes resources unless the user explicitly asks in this session. Read-only commands against a cluster the user points you to are fine. CI must never get cloud credentials.
- Fault injection (runbooks) only in the user's own lab or an authorized dev/staging cluster; every runbook keeps its "lab only" warning and a revert step.
- Pin every version: Terraform modules (exact), providers (`~>`), Helm charts (`targetRevision` exact), images (tag, digest for production), Hugging Face models (commit SHA in `model.revision`, never `main`).
- Version-dependent details (vLLM metric names and CLI flags, Karpenter API fields, GPU Operator values) must name the version they target. When you upgrade vLLM, re-check `/metrics` names in `observability/` and `vllm bench serve --help` against `benchmarks/run-bench.sh`.
- No secrets in Git. Gated models use `model.hfTokenSecret` (a Kubernetes Secret created out of band).

## Layout and boundaries
- `infra/modules/eks-gpu-platform/` — Terraform: VPC, EKS (system node group only), Karpenter IAM/SQS/controller, Argo CD + root Application. Nothing model-specific goes here.
- `environments/root.hcl`, `environments/<env>/env.hcl`, `environments/<env>/platform/terragrunt.hcl` — Terragrunt; environment differences only in `env.hcl` and inputs.
- `environments/<env>/values/` — Helm values: `vllm-common.yaml` (per env), `models/<served-name>.yaml` (per model), `gpu-nodepools.yaml`, `model-gateway.yaml`.
- `charts/vllm-model` (one model server), `charts/gpu-nodepools` (EC2NodeClass + NodePools), `charts/model-gateway` (path router).
- `platform/<component>/values.yaml` — values for external charts (GPU Operator, kube-prometheus-stack, KEDA).
- `gitops/<env>/` — Argo CD Applications (app of apps). Sync waves: 0 NodePools/GPU Operator, 1 monitoring/KEDA, 2 observability, 3 models/gateway.
- `observability/` — `dashboards/generate.py` is the source of the dashboard JSON (never edit the JSON by hand; regenerate). `rules/` are PrometheusRules; prices in `rules/cost.yaml` are user configuration (0 = unset).
- `benchmarks/` — `run-bench.sh` (wrapper around `vllm bench serve`), `summarize.py` (+ tests), `workloads/*.env`, `bench-pod.yaml`.
- `runbooks/NN-<slug>.md` — slugs match the guide's troubleshooting pages; alerts link to them.
- `routing/router-values.yaml` (lab 13) and `disaggregation/` (lab 14) — values for the llm-d router chart (pulled from ghcr.io; `make router` renders them) and the P/D DisaggregatedSet.
- `scheduling/dra/`, `scheduling/kueue/` (lab 17), `engines/` (lab 18, SGLang) — lab-only manifests applied by hand; `make manifests` checks them.
- `scripts/` — read-only helpers (`check-gpu.sh`, `cold-start-timeline.sh`, `stream-test.sh`) and `gpu-smoke-pod.yaml`.

### Adding a model
1. Get the Hugging Face commit SHA and `config.json` (layers, KV heads, head dim) and estimate VRAM with the guide's calculator.
2. Add `environments/<env>/values/models/<served-name>.yaml` and a `gitops/<env>/model-<served-name>.yaml` Application; add a gateway route. Lab-only variants (labs 12–18: TP, quantization, MoE, spec decoding, routing) get a values file only, with a "Lab NN only" header comment; the lab installs and removes them with Helm.
3. `make validate`.

## Validation (run before declaring done)
```bash
make validate   # terraform fmt, helm lint + render for every env × model (+kubeconform), kustomize,
                # promtool (if installed), dashboards up to date, python tests, shellcheck (or bash -n)
```
CI additionally runs `terraform validate`, `terragrunt hcl fmt --check`, kubeconform with CRD schemas, promtool and shellcheck. Scripts must work with macOS bash 3.2 (no associative arrays) and Linux bash.

## CI
- One workflow, `.github/workflows/validate.yml`: static checks only, no deploy, no credentials. Actions pinned to commit SHAs (same checkout version as the learning sites); downloaded tools are checksum-verified. `**.md` changes do not trigger CI.

## Agent instruction files
- `AGENTS.md` (this file) is the single source of instructions for every AI agent; `CLAUDE.md` imports it with `@AGENTS.md` and adds only Claude Code specifics.
- Change rules here, not in `CLAUDE.md`.
