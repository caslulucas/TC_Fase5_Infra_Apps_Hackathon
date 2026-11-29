variable "aws_region" {
  description = "AWS region used by the SolidaryTech production environment."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Project identifier used for naming and tagging."
  type        = string
  default     = "SolidaryTech"
}

variable "environment" {
  description = "Environment identifier."
  type        = string
  default     = "Production"
}

variable "cost_center" {
  description = "Cost center required by the SolidaryTech FinOps tagging policy."
  type        = string
  default     = "NGO-Core"
}

variable "managed_by" {
  description = "Tool responsible for managing the infrastructure."
  type        = string
  default     = "Terraform"
}

variable "owner" {
  description = "Logical owner of the infrastructure."
  type        = string
  default     = "Platform-Team"
}

variable "ngo_db_username" {
  description = "Master username for the NGO PostgreSQL database."
  type        = string
  sensitive   = true
}

variable "donation_db_username" {
  description = "Master username for the Donation PostgreSQL database."
  type        = string
  sensitive   = true
}


variable "kubernetes_version" {
  description = "Kubernetes version used by the SolidaryTech EKS cluster."
  type        = string
  default     = "1.34"
}
