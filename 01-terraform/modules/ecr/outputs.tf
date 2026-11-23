output "repository_arns" {
  description = "ARNs of the ECR repositories."

  value = {
    for name, repository in aws_ecr_repository.this :
    name => repository.arn
  }
}

output "repository_urls" {
  description = "URLs used to push and pull images from ECR."

  value = {
    for name, repository in aws_ecr_repository.this :
    name => repository.repository_url
  }
}
