mock_provider "aws" {}

variables {
  name          = "solidarytech-test-db"
  database_name = "test_db"
  username      = "dbadmin"

  subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  vpc_id     = "vpc-0123456789abcdef0"

  allowed_security_group_ids = {
    eks_cluster = "sg-0123456789abcdef0"
  }

  engine_version          = "17"
  instance_class          = "db.t4g.micro"
  allocated_storage       = 20
  max_allocated_storage   = 100
  backup_retention_period = 7
  multi_az                = false
  deletion_protection     = true
  skip_final_snapshot     = false
  apply_immediately       = false
  tags                    = {}
}

run "primary_without_snapshot" {
  command = plan

  assert {
    condition     = aws_db_instance.this.db_name == var.database_name
    error_message = "O fluxo primário deve manter o nome do banco para criação normal."
  }
}

run "dr_without_snapshot_is_blocked" {
  command = plan

  variables {
    require_snapshot_restore = true
  }

  expect_failures = [aws_db_instance.this]
}

run "dr_with_snapshot_is_allowed" {
  command = plan

  variables {
    require_snapshot_restore = true
    snapshot_identifier      = "solidarytech-test-snapshot"
  }

  assert {
    condition     = aws_db_instance.this.snapshot_identifier == var.snapshot_identifier
    error_message = "O RDS deve receber o identificador do snapshot informado."
  }
}