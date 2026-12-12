# Values that differ between environments. Everything else lives in root.hcl or the module defaults.
locals {
  env                = "staging"
  region             = "us-west-2" # check GPU instance offerings and quota in this region first
  azs                = ["us-west-2a", "us-west-2b", "us-west-2c"]
  vpc_cidr           = "10.41.0.0/16"
  single_nat_gateway = false
  system_node_count  = 3
}
