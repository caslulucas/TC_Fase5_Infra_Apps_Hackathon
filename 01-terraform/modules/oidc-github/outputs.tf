output "role_arn" {
  description = "IAM Role ARN assumed by GitHub Actions using OIDC."
  value       = aws_iam_role.github_actions.arn
}

output "oidc_provider_arn" {
  description = "GitHub Actions OIDC provider ARN."
  value       = local.oidc_provider_arn
}
