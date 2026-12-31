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

variable "existing_cluster_role_arn" {
  description = "ARN de uma role preexistente e autorizada para o control plane do EKS."
  type        = string
  default     = null
  nullable    = true
}

variable "existing_node_role_arn" {
  description = "ARN de uma role preexistente e autorizada para os nós gerenciados do EKS."
  type        = string
  default     = null
  nullable    = true
}

variable "enable_github_oidc" {
  description = "Gerencia o provedor OIDC, a role do GitHub Actions e a política de publicação no ECR."
  type        = bool
  default     = true
  nullable    = false
}

variable "availability_zones" {
  description = "Duas zonas de disponibilidade da região AWS usada pelo ambiente."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
  nullable    = false

  validation {
    condition = length(var.availability_zones) == 2 && length(distinct(var.availability_zones)) == 2 && alltrue([
      for az in var.availability_zones : can(regex("^${var.aws_region}[a-z]$", az))
    ])
    error_message = "Informe duas zonas distintas da região definida em aws_region."
  }
}

variable "dr_rds_snapshots" {
  description = "Identificadores dos snapshots de NGO e Donation já disponíveis na região de DR."
  type = object({
    ngo      = string
    donation = string
  })
  default = null

  validation {
    condition = var.dr_rds_snapshots == null ? true : alltrue([
      for id in values(var.dr_rds_snapshots) :
      id == null ? false : trimspace(id) != ""
    ])
    error_message = "Ao configurar a restauração, informe os dois snapshots: NGO e Donation."
  }
}

variable "dr_restore_required" {
  description = "Ativa a restauração obrigatória dos bancos no ambiente de DR."
  type        = bool
  default     = false
}