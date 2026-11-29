variable "name" {
  description = "Name prefix used for networking resources."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block assigned to the VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones used by the VPC."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "At least two availability zones must be provided."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_cidrs) >= 2
    error_message = "At least two public subnet CIDRs must be provided."
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_cidrs) >= 2
    error_message = "At least two private subnet CIDRs must be provided."
  }
}

variable "enable_nat_gateway" {
  description = "Create a NAT Gateway for outbound internet access from private subnets."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to networking resources."
  type        = map(string)
  default     = {}
}

variable "aws_region" {
  description = "AWS region used to build VPC endpoint service names."
  type        = string
}

variable "enable_vpc_endpoints" {
  description = "Create private VPC endpoints for AWS services used by the platform."
  type        = bool
  default     = false
}

variable "interface_endpoint_services" {
  description = "AWS interface endpoint service suffixes."
  type        = set(string)

  default = [
    "ecr.api",
    "ecr.dkr",
    "sts",
    "logs",
    "sqs",
    "secretsmanager",
  ]
}

