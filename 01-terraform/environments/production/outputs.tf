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
