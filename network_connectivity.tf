#
# Account-level Network Connectivity Configuration (shared). One per region; workspaces
# attach to it per-workspace via databricks_mws_ncc_binding (added in the workspace module).
#
module "network_connectivity" {
  count  = local.is_production ? 1 : 0
  source = "./modules/databricks_account/network_connectivity_configuration"

  prefix = var.prefix
  region = var.aws_region
}

# vim: ft=tf sw=2 ts=2 et
