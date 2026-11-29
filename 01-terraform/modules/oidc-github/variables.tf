variable "name" {
  description = "Name prefix used for GitHub Actions IAM resources."
  type        = string
}

variable "github_owner" {
  description = "GitHub organization or username that owns the repository."
  type        = string
}

variable "github_repository" {
  description = "GitHub repository allowed to assume the AWS IAM role."
  type        = string
}

variable "allowed_branches" {
  description = "Git branches allowed to assume the AWS IAM role."
  type        = set(string)
  default     = ["master"]
}

variable "ecr_repository_arns" {
  description = "ECR repository ARNs GitHub Actions is allowed to push to."
  type        = set(string)
}

variable "create_oidc_provider" {
  description = "Create the GitHub Actions AWS OIDC provider."
  type        = bool
  default     = true
}

variable "existing_oidc_provider_arn" {
  description = "Existing GitHub Actions OIDC provider ARN when creation is disabled."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to IAM resources."
  type        = map(string)
  default     = {}
}
