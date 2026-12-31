variable "name" {
  description = "Logical name used for RDS resources."
  type        = string
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9_]*$", var.database_name))
    error_message = "database_name must start with a letter and contain only letters, numbers, and underscores."
  }
}

variable "username" {
  description = "Master username for PostgreSQL."
  type        = string
  sensitive   = true
}


variable "subnet_ids" {
  description = "Private subnet IDs used by the RDS DB subnet group."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "At least two private subnet IDs must be provided."
  }
}

variable "vpc_id" {
  description = "VPC ID where RDS resources will be created."
  type        = string
}

variable "allowed_security_group_ids" {
  description = "Mapa de nomes estáveis para os IDs de Security Groups autorizados a acessar o PostgreSQL."
  type        = map(string)
  default     = {}
}

variable "engine_version" {
  description = "PostgreSQL engine version."
  type        = string
  default     = "17"
}

variable "instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage" {
  description = "Initial storage size in GiB."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20
    error_message = "allocated_storage must be at least 20 GiB."
  }
}

variable "max_allocated_storage" {
  description = "Maximum storage size in GiB for storage autoscaling."
  type        = number
  default     = 100
}

variable "backup_retention_period" {
  description = "Number of days automated backups are retained."
  type        = number
  default     = 7

  validation {
    condition = (
      var.backup_retention_period >= 0 &&
      var.backup_retention_period <= 35
    )
    error_message = "backup_retention_period must be between 0 and 35 days."
  }
}

variable "multi_az" {
  description = "Enable Multi-AZ deployment."
  type        = bool
  default     = false
}

variable "deletion_protection" {
  description = "Enable RDS deletion protection."
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot when deleting the database."
  type        = bool
  default     = false
}

variable "apply_immediately" {
  description = "Apply RDS modifications immediately."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to RDS resources."
  type        = map(string)
  default     = {}
}

variable "snapshot_identifier" {
  description = "Snapshot de origem para restaurar a instância. Null cria um banco novo."
  type        = string
  default     = null
}

variable "require_snapshot_restore" {
  description = "Exige um snapshot para criar a instância em modo de recuperação."
  type        = bool
  default     = false
}
