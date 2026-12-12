# Shared Terragrunt settings, included by every unit (environments/<env>/<unit>/terragrunt.hcl).
# Evaluated in the context of the including unit, so find_in_parent_folders finds that env's env.hcl.

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

# One state file per env and unit: s3://<bucket>/<env>/<unit>/terraform.tfstate.
# The bucket must exist beforehand (see README "Bootstrap"); S3 native locking, no DynamoDB.
remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket       = "k8s-inference-lab-tfstate-${get_aws_account_id()}"
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = local.env.region
    encrypt      = true
    use_lockfile = true
  }
}

generate "provider_aws" {
  path      = "provider_aws.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    provider "aws" {
      region = "${local.env.region}"
      default_tags {
        tags = {
          project    = "k8s-inference-lab"
          env        = "${local.env.env}"
          managed-by = "terragrunt"
        }
      }
    }
  EOF
}

inputs = {
  region = local.env.region
  tags = {
    project = "k8s-inference-lab"
    env     = local.env.env
  }
}
