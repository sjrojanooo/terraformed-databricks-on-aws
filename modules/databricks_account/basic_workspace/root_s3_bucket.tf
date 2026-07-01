#
# Per-workspace root (DBFS) S3 bucket and its Databricks access policy. The bucket
# is per-workspace (Databricks recommends not sharing root storage across
# workspaces). Encrypted with SSE-S3; public access fully blocked.
#

resource "aws_s3_bucket" "root" {
  bucket        = "${var.prefix}-${var.workspace_name}-root"
  force_destroy = var.force_destroy

  tags = {
    Name = "${var.prefix}-${var.workspace_name}-root"
  }
}

resource "aws_s3_bucket_versioning" "root" {
  bucket = aws_s3_bucket.root.id
  versioning_configuration {
    status = "Disabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "root" {
  bucket = aws_s3_bucket.root.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "root" {
  bucket                  = aws_s3_bucket.root.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Databricks access policy on the root bucket (required before a workspace uses it).
data "databricks_aws_bucket_policy" "root" {
  bucket = aws_s3_bucket.root.bucket
}

resource "aws_s3_bucket_policy" "root" {
  bucket = aws_s3_bucket.root.id
  policy = data.databricks_aws_bucket_policy.root.json

  depends_on = [aws_s3_bucket_public_access_block.root]
}

# Account-level registration of the root bucket (1:1 with this workspace).
resource "databricks_mws_storage_configurations" "this" {
  account_id                 = var.databricks_account_id
  bucket_name                = aws_s3_bucket.root.bucket
  storage_configuration_name = "${var.prefix}-${var.workspace_name}-storage"
}

# vim: ft=tf sw=2 ts=2 et
