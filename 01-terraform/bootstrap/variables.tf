variable "aws_region" {
  description = "AWS region used by the Terraform backend bucket."
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name used to store Terraform state."
  type        = string
}

variable "tags" {
  description = "Tags applied to Terraform backend resources."
  type        = map(string)

  default = {
    Project     = "SolidaryTech"
    Environment = "Production"
    CostCenter  = "NGO-Core"
    ManagedBy   = "Terraform"
    Purpose     = "TerraformState"
  }
}
