resource "aws_kms_key" "backup" {
  description = "KMS key for SolidaryTech backup encryption"

  enable_key_rotation     = true
  deletion_window_in_days = 7

  tags = merge(
    var.tags,
    {
      Name    = "${var.bucket_name}-kms"
      Purpose = "DisasterRecovery"
    }
  )
}

resource "aws_kms_alias" "backup" {
  name          = "alias/${var.bucket_name}"
  target_key_id = aws_kms_key.backup.key_id
}

resource "aws_s3_bucket" "this" {
  bucket        = var.bucket_name
  force_destroy = var.force_destroy

  tags = merge(
    var.tags,
    {
      Name    = var.bucket_name
      Purpose = "DisasterRecovery"
    }
  )
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    bucket_key_enabled = true

    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.backup.arn
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  depends_on = [
    aws_s3_bucket_versioning.this,
  ]

  rule {
    id     = "noncurrent-backup-retention"
    status = "Enabled"

    noncurrent_version_expiration {
      noncurrent_days = var.noncurrent_version_expiration_days
    }
  }
}
