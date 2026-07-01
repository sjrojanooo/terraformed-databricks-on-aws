#
# Per-workspace resources. One module instance per Databricks workspace; the
# shared cross-account credential (cross_account_credential.tf) is referenced by
# all of them. Add more `module "workspace_*"` blocks as workspaces are added.
#
module "workspace_primary" {
  source = "./modules/databricks_account/basic_workspace"

  prefix                = var.prefix
  workspace_name        = "engineering"
  databricks_account_id = var.databricks_account_id
  region                = var.aws_region
  credentials_id        = databricks_mws_credentials.cross_account.credentials_id
  metastore_id          = module.metastore.metastore_id

  # Per-workspace Databricks access. admins -> ADMIN, users -> USER (admins implied).
  # Only list people who already exist in Databricks (logged in via SSO/JIT).
  admins = [var.admin_user_email]
}

# vim: ft=tf sw=2 ts=2 et
