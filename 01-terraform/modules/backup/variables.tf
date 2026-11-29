variable "bucket_name" {
  description = "S3 bucket used for SolidaryTech Kubernetes backups."
  type        = string
}

variable "force_destroy" {
  description = "Allow Terraform to delete the backup bucket even when it contains objects."
  type        = bool
  default     = false
}

variable "noncurrent_version_expiration_days" {
  description = "Number of days to retain noncurrent backup object versions."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags applied to backup resources."
  type        = map(string)
  default     = {}
}
