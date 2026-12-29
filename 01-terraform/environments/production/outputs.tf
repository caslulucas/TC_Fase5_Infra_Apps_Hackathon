output "environment_metadata" {
  description = "Metadata for the SolidaryTech production environment."

  value = {
    project     = var.project
    environment = var.environment
    cost_center = var.cost_center
    aws_region  = var.aws_region
    managed_by  = var.managed_by
    owner       = var.owner
  }
}

output "ecr_repository_urls" {
  description = "ECR repository URLs for SolidaryTech services."
  value       = module.ecr.repository_urls
}

output "ecr_repository_arns" {
  description = "ECR repository ARNs for SolidaryTech services."
  value       = module.ecr.repository_arns
}

output "sqs_queue_url" {
  description = "SQS queue URL used by donation-service."
  value       = module.sqs.queue_url
}

output "sqs_queue_arn" {
  description = "ARN of the donation events SQS queue."
  value       = module.sqs.queue_arn
}

output "sqs_dlq_arn" {
  description = "ARN of the donation events dead-letter queue."
  value       = module.sqs.dlq_arn
}

output "dynamodb_table_name" {
  description = "DynamoDB table used by volunteer-service."
  value       = module.dynamodb.table_name
}

output "dynamodb_table_arn" {
  description = "ARN of the volunteer DynamoDB table."
  value       = module.dynamodb.table_arn
}

output "dynamodb_gsi_name" {
  description = "DynamoDB GSI used to query volunteers by NGO."
  value       = module.dynamodb.gsi_name
}

output "vpc_id" {
  description = "ID of the SolidaryTech VPC."
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = module.network.private_subnet_ids
}

output "nat_gateway_id" {
  description = "NAT Gateway ID when enabled."
  value       = module.network.nat_gateway_id
}

output "github_actions_role_arn" {
  description = "IAM Role ARN used by GitHub Actions through OIDC."
  value       = var.enable_github_oidc ? module.github_oidc[0].role_arn : null
}

output "eks_cluster_name" {
  description = "SolidaryTech EKS cluster name."
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "SolidaryTech Kubernetes API endpoint."
  value       = module.eks.cluster_endpoint
}

output "eks_cluster_security_group_id" {
  description = "Security Group created by EKS for the cluster."
  value       = module.eks.cluster_security_group_id
}

output "eks_node_role_arn" {
  description = "IAM Role used by EKS managed nodes."
  value       = module.eks.node_role_arn
}

output "eks_secrets_kms_key_arn" {
  description = "KMS key used to encrypt Kubernetes secrets."
  value       = module.eks.secrets_kms_key_arn
}

output "ngo_rds_endpoint" {
  description = "PostgreSQL endpoint used by ngo-service."
  value       = module.ngo_rds.endpoint
}

output "ngo_rds_secret_arn" {
  description = "Secrets Manager ARN containing NGO RDS master credentials."
  value       = module.ngo_rds.master_user_secret_arn
  sensitive   = true
}

output "donation_rds_endpoint" {
  description = "PostgreSQL endpoint used by donation-service."
  value       = module.donation_rds.endpoint
}

output "donation_rds_secret_arn" {
  description = "Secrets Manager ARN containing Donation RDS master credentials."
  value       = module.donation_rds.master_user_secret_arn
  sensitive   = true
}
