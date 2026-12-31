resource "aws_db_subnet_group" "this" {
  name       = "${var.name}-subnet-group"
  subnet_ids = var.subnet_ids

  tags = merge(
    var.tags,
    {
      Name = "${var.name}-subnet-group"
    }
  )
}

resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "Security group for ${var.name} PostgreSQL RDS"
  vpc_id      = var.vpc_id

  tags = merge(
    var.tags,
    {
      Name = "${var.name}-sg"
    }
  )
}

resource "aws_vpc_security_group_ingress_rule" "postgresql" {
  for_each = var.allowed_security_group_ids

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = each.value

  from_port   = 5432
  to_port     = 5432
  ip_protocol = "tcp"

  description = "PostgreSQL access from authorized application security group"
}

resource "aws_db_instance" "this" {
  identifier          = var.name
  snapshot_identifier = var.snapshot_identifier

  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  db_name  = var.snapshot_identifier == null ? var.database_name : null
  username = var.snapshot_identifier == null ? var.username : null
  password = var.snapshot_identifier == null ? true : null
  port     = 5432

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]

  publicly_accessible = false
  multi_az            = var.multi_az

  backup_retention_period = var.backup_retention_period

  deletion_protection = var.deletion_protection
  skip_final_snapshot = var.skip_final_snapshot

  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name}-final-snapshot"

  auto_minor_version_upgrade = true
  apply_immediately          = var.apply_immediately

  copy_tags_to_snapshot = true

  lifecycle {
    precondition {
      condition = var.require_snapshot_restore == (
        var.snapshot_identifier == null ? false : trimspace(var.snapshot_identifier) != ""
      )
      error_message = "No modo DR, informe o snapshot de origem. Fora do modo DR, não informe snapshot."
    }
  }

  tags = merge(
    var.tags,
    {
      Name     = var.name
      Database = var.database_name
    }
  )

}
