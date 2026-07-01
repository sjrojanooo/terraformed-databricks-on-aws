#
# The Databricks workspace this module provisions. Assembles the shared
# cross-account credential (from root) with this workspace's storage config
# (root_s3_bucket.tf) and network registration (network.tf).
#
# Minimal Premium classic workspace -- no CMK / PrivateLink / PAS (Enterprise-only);
# pricing_tier is inferred from the account.
#
resource "databricks_mws_workspaces" "this" {
  account_id     = var.databricks_account_id
  workspace_name = "${var.prefix}-${var.workspace_name}"
  aws_region     = var.region

  credentials_id           = var.credentials_id
  storage_configuration_id = databricks_mws_storage_configurations.this.storage_configuration_id
  network_id               = databricks_mws_networks.this.network_id
}

# Attach the workspace to the shared regional Unity Catalog metastore.
module "metastore_assignment" {
  source = "../unity_catalog_metastore_assignment"

  workspace_id = databricks_mws_workspaces.this.workspace_id
  metastore_id = var.metastore_id
}

# Assign account users to this workspace (admins -> ADMIN, everyone else -> USER).
# Per-workspace, so admin rights here are independent of any other workspace.
module "user_assignment" {
  source = "../user_assignment"

  workspace_id = databricks_mws_workspaces.this.workspace_id
  users        = var.users
  admins       = var.admins
}

# vim: ft=tf sw=2 ts=2 et
