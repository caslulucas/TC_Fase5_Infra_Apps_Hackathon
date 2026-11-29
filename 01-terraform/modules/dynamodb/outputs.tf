output "table_name" {
  description = "Name of the DynamoDB table."
  value       = aws_dynamodb_table.this.name
}

output "table_arn" {
  description = "ARN of the DynamoDB table."
  value       = aws_dynamodb_table.this.arn
}

output "gsi_name" {
  description = "Name of the NGO lookup global secondary index."
  value       = "ngo_id-index"
}
