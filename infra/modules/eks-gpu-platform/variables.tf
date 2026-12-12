variable "name" {
  description = "Cluster name; also the Karpenter discovery tag value and the prefix for IAM resources."
  type        = string
}

variable "region" {
  description = "AWS region (used for the kubeconfig exec command)."
  type        = string
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version. Check Karpenter and GPU Operator support before raising it."
  type        = string
  default     = "1.36"
}

variable "vpc_cidr" {
  description = "VPC CIDR. Private subnets get the first three /20s, public subnets small /24s."
  type        = string
}

variable "azs" {
  description = "Availability zones. Use zones that offer the GPU instance types you need (aws ec2 describe-instance-type-offerings)."
  type        = list(string)
}

variable "single_nat_gateway" {
  description = "One NAT gateway for the whole VPC (cheaper, fine for dev) instead of one per AZ."
  type        = bool
  default     = true
}

variable "system_node_instance_types" {
  description = "Instance types for the small managed node group that runs Karpenter, CoreDNS, Argo CD and monitoring. GPU nodes come from Karpenter."
  type        = list(string)
  default     = ["m7i.large"]
}

variable "system_node_count" {
  description = "Desired (and minimum) size of the system node group."
  type        = number
  default     = 2
}

variable "karpenter_version" {
  description = "Karpenter Helm chart version (oci://public.ecr.aws/karpenter/karpenter)."
  type        = string
  default     = "1.15.4"
}

variable "karpenter_enable_dra" {
  description = "Let Karpenter launch nodes for pending DRA ResourceClaims (alpha in 1.15; lab 17 only)."
  type        = bool
  default     = false
}

variable "argocd_chart_version" {
  description = "argo-cd Helm chart version (https://argoproj.github.io/argo-helm)."
  type        = string
  default     = "10.20.9"
}

variable "gitops_repo_url" {
  description = "Git repository Argo CD syncs from."
  type        = string
  default     = "https://github.com/w22116972/k8s-inference-lab.git"
}

variable "gitops_revision" {
  description = "Branch, tag or commit Argo CD tracks."
  type        = string
  default     = "main"
}

variable "gitops_path" {
  description = "Directory with this environment's Argo CD Applications, e.g. gitops/dev."
  type        = string
}

variable "tags" {
  description = "Tags added to every AWS resource."
  type        = map(string)
  default     = {}
}
