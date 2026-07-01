#
# Account-level serverless network policy (shared, permissive -- blocks no users).
# Attached per-workspace via databricks_workspace_network_option (added in the workspace
# module). One policy per account here; tighten egress later if/when needed.
#
module "network_policy" {
  count  = local.is_production ? 1 : 0
  source = "./modules/databricks_account/network_policy"

  prefix = var.prefix
}

# vim: ft=tf sw=2 ts=2 et
