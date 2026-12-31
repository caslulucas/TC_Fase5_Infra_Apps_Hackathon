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

  availability_zones = var.availability_zones

  public_subnet_cidrs = [
    "10.20.0.0/24",
    "10.20.1.0/24",
  ]

  private_subnet_cidrs = [
    "10.20.10.0/24",
    "10.20.11.0/24",
  ]

  aws_region           = var.aws_region
  enable_nat_gateway   = false
  enable_vpc_endpoints = false

  tags = local.common_tags
}

module "github_oidc" {
  source = "../../modules/oidc-github"

  name              = local.name_prefix
  github_owner      = "caslulucas"
  github_repository = "TC_Fase5_Infra_Apps_Hackathon"

  count = var.enable_github_oidc ? 1 : 0

  allowed_branches = [
    "master",
  ]

  ecr_repository_arns = toset(
    values(module.ecr.repository_arns)
  )

  create_oidc_provider = true

  tags = local.common_tags
}

module "eks" {
  source = "../../modules/eks"

  cluster_name       = "${local.name_prefix}-eks"
  kubernetes_version = var.kubernetes_version

  existing_cluster_role_arn = var.existing_cluster_role_arn
  existing_node_role_arn    = var.existing_node_role_arn

  subnet_ids = module.network.private_subnet_ids

  node_instance_types = [
    "t3.medium",
  ]

  node_capacity_type = "ON_DEMAND"

  node_min_size     = 1
  node_desired_size = 1
  node_max_size     = 3

  endpoint_private_access = true
  endpoint_public_access  = false

  tags = local.common_tags
}

module "ngo_rds" {
  source = "../../modules/rds"

  name          = "${local.name_prefix}-ngo-db"
  database_name = "ngo_db"
  username      = var.ngo_db_username

  subnet_ids = module.network.private_subnet_ids
  vpc_id     = module.network.vpc_id

  snapshot_identifier      = var.dr_rds_snapshots == null ? null : var.dr_rds_snapshots.ngo
  require_snapshot_restore = var.dr_restore_required

  allowed_security_group_ids = {
    eks_cluster = module.eks.cluster_security_group_id
  }

  engine_version = "17"
  instance_class = "db.t4g.micro"

  allocated_storage     = 20
  max_allocated_storage = 100

  backup_retention_period = 7

  multi_az            = false
  deletion_protection = true
  skip_final_snapshot = false
  apply_immediately   = false

  tags = merge(
    local.common_tags,
    {
      Service = "ngo-service"
    }
  )
}

module "donation_rds" {
  source = "../../modules/rds"

  name          = "${local.name_prefix}-donation-db"
  database_name = "donation_db"
  username      = var.donation_db_username

  subnet_ids = module.network.private_subnet_ids
  vpc_id     = module.network.vpc_id

  snapshot_identifier      = var.dr_rds_snapshots == null ? null : var.dr_rds_snapshots.donation
  require_snapshot_restore = var.dr_restore_required

  allowed_security_group_ids = {
    eks_cluster = module.eks.cluster_security_group_id
  }

  engine_version = "17"
  instance_class = "db.t4g.micro"

  allocated_storage     = 20
  max_allocated_storage = 100

  backup_retention_period = 7

  multi_az            = false
  deletion_protection = true
  skip_final_snapshot = false
  apply_immediately   = false

  tags = merge(
    local.common_tags,
    {
      Service     = "donation-service"
      Criticality = "HotPath"
    }
  )
}
