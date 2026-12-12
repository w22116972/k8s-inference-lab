include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_repo_root()}/infra/modules/eks-gpu-platform"
}

inputs = {
  name               = "k8s-inference-${local.env.env}"
  azs                = local.env.azs
  vpc_cidr           = local.env.vpc_cidr
  single_nat_gateway = local.env.single_nat_gateway
  system_node_count  = local.env.system_node_count
  gitops_path        = "gitops/${local.env.env}"
}
