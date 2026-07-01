#
# Account-level audit log delivery to S3. Self-contained: its own bucket, IAM role,
# log-delivery credential, and storage config. Account-wide (one config covers every
# workspace), so it lives at the root/shared layer -- not per-workspace.
#
# NOTE: Databricks allows audit log delivery to be configured at most twice per
# account. To adopt a config that already exists on another account, terraform
# import it rather than creating a duplicate.
#

resource "aws_s3_bucket" "log_delivery" {
  bucket        = "${var.prefix}-audit-log-delivery"
  force_destroy = var.force_destroy

  tags = {
    Name = "${var.prefix}-audit-log-delivery"
  }
}

resource "aws_s3_bucket_public_access_block" "log_delivery" {
  bucket                  = aws_s3_bucket.log_delivery.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
  depends_on              = [aws_s3_bucket.log_delivery]
}

resource "aws_s3_bucket_versioning" "log_delivery" {
  bucket = aws_s3_bucket.log_delivery.id
  versioning_configuration {
    status = "Disabled"
  }
}

# Bucket policy granting the log-delivery role write access.
data "databricks_aws_bucket_policy" "log_delivery" {
  full_access_role = aws_iam_role.log_delivery.arn
  aws_partition    = var.aws_assume_partition
  bucket           = aws_s3_bucket.log_delivery.bucket
}

resource "aws_s3_bucket_policy" "log_delivery" {
  bucket = aws_s3_bucket.log_delivery.id
  policy = data.databricks_aws_bucket_policy.log_delivery.json
}

# Trust policy for the log-delivery role (for_log_delivery -> Databricks log-delivery principal).
data "databricks_aws_assume_role_policy" "log_delivery" {
  external_id      = var.databricks_account_id
  for_log_delivery = true
  aws_partition    = var.aws_assume_partition
}

resource "aws_iam_role" "log_delivery" {
  name               = "${var.prefix}-audit-log-delivery-role"
  description        = "Databricks audit log delivery role"
  assume_role_policy = data.databricks_aws_assume_role_policy.log_delivery.json

  tags = {
    Name = "${var.prefix}-audit-log-delivery-role"
  }
}

# Wait out IAM propagation before Databricks validates the role on registration.
resource "time_sleep" "role_propagation" {
  depends_on      = [aws_iam_role.log_delivery]
  create_duration = "20s"
}

resource "databricks_mws_credentials" "log_writer" {
  credentials_name = "${var.prefix}-audit-log-delivery-credential"
  role_arn         = aws_iam_role.log_delivery.arn

  depends_on = [time_sleep.role_propagation]
}

resource "databricks_mws_storage_configurations" "log_bucket" {
  account_id                 = var.databricks_account_id
  storage_configuration_name = "${var.prefix}-audit-log-delivery-storage"
  bucket_name                = aws_s3_bucket.log_delivery.bucket
}

resource "databricks_mws_log_delivery" "audit_logs" {
  account_id               = var.databricks_account_id
  credentials_id           = databricks_mws_credentials.log_writer.credentials_id
  storage_configuration_id = databricks_mws_storage_configurations.log_bucket.storage_configuration_id
  delivery_path_prefix     = "audit-logs"
  config_name              = "Audit Logs"
  log_type                 = "AUDIT_LOGS"
  output_format            = "JSON"
}

# vim: ft=tf sw=2 ts=2 et
