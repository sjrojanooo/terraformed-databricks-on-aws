#
# Outputs from the base Terraform run.

# The CI identity resources are production-only (count-gated); one() yields null off-prod.
output "oidc_provider_arn" {
  description = "ARN of the GitHub OIDC identity provider (production only)"
  value       = one(module.github_oidc_deployer[*].oidc_provider_arn)
}

output "deployer_role_arn" {
  description = "Role GitHub Actions assumes on push to `production` (production only)"
  value       = one(module.github_oidc_deployer[*].oidc_role)
}

output "plan_role_arn" {
  description = "Read-only role GitHub Actions assumes on pull_request (production only)"
  value       = one(module.github_oidc_plan[*].oidc_role)
}

output "databricks_ci_client_id" {
  description = "Databricks SP application id GitHub Actions federates into (production only)"
  value       = one(databricks_service_principal.github_ci[*].application_id)
}

output "cross_account_role_arn" {
  description = "Databricks cross-account role ARN registered as the MWS credentials object"
  value       = aws_iam_role.cross_account.arn
}

output "databricks_credentials_id" {
  description = "Databricks MWS credentials id (reference from databricks_mws_workspaces when building a workspace)"
  value       = databricks_mws_credentials.cross_account.credentials_id
}

output "workspace_primary_storage_configuration_id" {
  description = "Storage configuration id for the primary workspace"
  value       = module.workspace_primary.storage_configuration_id
}

output "workspace_primary_url" {
  description = "URL of the primary Databricks workspace"
  value       = module.workspace_primary.workspace_url
}

output "workspace_primary_id" {
  description = "ID of the primary Databricks workspace"
  value       = module.workspace_primary.workspace_id
}

output "metastore_id" {
  description = "Unity Catalog metastore id (shared, regional)"
  value       = module.metastore.metastore_id
}

# vim: ft=tf sw=2 ts=2 et
