# gitops/staging

Argo CD Applications for the `staging` environment. The root Application (created by Terraform in
`infra/modules/eks-gpu-platform`) syncs this folder; each file is one Application.

Sync waves: 0 = NodePools and GPU Operator, 1 = monitoring and KEDA (CRDs), 2 = dashboards and rules,
3 = models and gateway. External charts are pinned to exact versions.
