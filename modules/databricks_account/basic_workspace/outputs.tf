#
# Outputs from the per-workspace storage module.

output "storage_configuration_id" {
  description = "Storage configuration id (reference from databricks_mws_workspaces)."
  value       = databricks_mws_storage_configurations.this.storage_configuration_id
}

output "root_bucket_name" {
  description = "Name of the workspace root S3 bucket."
  value       = aws_s3_bucket.root.bucket
}

output "root_bucket_arn" {
  description = "ARN of the workspace root S3 bucket."
  value       = aws_s3_bucket.root.arn
}

output "workspace_id" {
  description = "Databricks workspace id."
  value       = databricks_mws_workspaces.this.workspace_id
}

output "workspace_url" {
  description = "Databricks workspace URL."
  value       = databricks_mws_workspaces.this.workspace_url
}

# vim: ft=tf sw=2 ts=2 et
