output "bucket_name" {
  description = "Name of the SolidaryTech backup bucket."
  value       = aws_s3_bucket.this.bucket
}

output "bucket_arn" {
  description = "ARN of the SolidaryTech backup bucket."
  value       = aws_s3_bucket.this.arn
}

output "kms_key_arn" {
  description = "KMS key ARN used to encrypt SolidaryTech backups."
  value       = aws_kms_key.backup.arn
}

output "kms_alias_name" {
  description = "KMS alias used by the SolidaryTech backup bucket."
  value       = aws_kms_alias.backup.name
}
