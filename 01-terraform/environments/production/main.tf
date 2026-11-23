locals {
  name_prefix = lower("${var.project}-${var.environment}")

  common_tags = {
    Project     = var.project
    Environment = var.environment
    CostCenter  = var.cost_center
    ManagedBy   = var.managed_by
    Owner       = var.owner
  }
}

module "ecr" {
  source = "../../modules/ecr"

  repository_names = [
    "solidarytech/ngo-service",
    "solidarytech/donation-service",
    "solidarytech/volunteer-service",
  ]

  image_tag_mutability          = "IMMUTABLE"
  scan_on_push                  = true
  untagged_image_retention_days = 7

  tags = local.common_tags
}

module "sqs" {
  source = "../../modules/sqs"

  queue_name = "solidary-donations"

  visibility_timeout_seconds = 30
  message_retention_seconds  = 345600
  receive_wait_time_seconds  = 20
  enable_dlq                 = true
  max_receive_count          = 5

  tags = local.common_tags
}

module "dynamodb" {
  source = "../../modules/dynamodb"

  table_name = "SolidaryTechVolunteers"

  billing_mode                   = "PAY_PER_REQUEST"
  point_in_time_recovery_enabled = true

  tags = local.common_tags
}

module "network" {
  source = "../../modules/network"

  name     = local.name_prefix
  vpc_cidr = "10.20.0.0/16"

  availability_zones = [
    "us-east-1a",
    "us-east-1b",
  ]

  public_subnet_cidrs = [
    "10.20.0.0/24",
    "10.20.1.0/24",
  ]

  private_subnet_cidrs = [
    "10.20.10.0/24",
    "10.20.11.0/24",
  ]

  enable_nat_gateway = false

  tags = local.common_tags
}
