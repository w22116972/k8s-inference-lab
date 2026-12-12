output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "karpenter_node_role_name" {
  description = "Use as spec.role in the EC2NodeClass (charts/gpu-nodepools values)."
  value       = module.karpenter.node_iam_role_name
}

output "karpenter_interruption_queue" {
  value = module.karpenter.queue_name
}

output "kubeconfig_command" {
  value = "aws eks update-kubeconfig --name ${module.eks.cluster_name} --region ${var.region}"
}
