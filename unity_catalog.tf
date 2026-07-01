#
# Shared, account-level Unity Catalog. The metastore is regional (one per region)
# and reused by every workspace in that region, so it lives here, not per-workspace.
# Workspaces attach to it via databricks_metastore_assignment in the workspace module.
#
module "metastore" {
  source = "./modules/databricks_account/unity_catalog_metastore_creation"

  region = var.aws_region
  # Production creates the one regional metastore; every other state looks it up
  # (data source) so a dev apply/destroy only ever references it, never manages it.
  metastore_exists      = !local.is_production
  custom_metastore_name = var.custom_metastore_name
}

# vim: ft=tf sw=2 ts=2 et
