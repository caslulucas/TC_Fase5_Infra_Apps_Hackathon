variable "repository_names" {
  description = "Names of the ECR repositories managed by this module."
  type        = set(string)

  validation {
    condition     = length(var.repository_names) > 0
    error_message = "At least one ECR repository must be defined."
  }
}

variable "image_tag_mutability" {
  description = "Tag mutability configuration for the repositories."
  type        = string
  default     = "IMMUTABLE"

  validation {
    condition = contains(
      ["MUTABLE", "IMMUTABLE"],
      var.image_tag_mutability
    )
    error_message = "image_tag_mutability must be MUTABLE or IMMUTABLE."
  }
}

variable "scan_on_push" {
  description = "Enable ECR basic image scanning on push."
  type        = bool
  default     = true
}

variable "untagged_image_retention_days" {
  description = "Number of days to keep untagged images."
  type        = number
  default     = 7

  validation {
    condition     = var.untagged_image_retention_days >= 1
    error_message = "Untagged image retention must be at least one day."
  }
}

variable "tags" {
  description = "Additional tags applied to ECR repositories."
  type        = map(string)
  default     = {}
}
