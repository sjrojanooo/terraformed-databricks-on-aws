#
# Network Connectivity Configuration (NCC) -- account-level, region-shared object for
# serverless network connectivity (stable egress IPs / private endpoints). Created once
# per region; workspaces attach to it per-workspace via databricks_mws_ncc_binding.
#

resource "databricks_mws_network_connectivity_config" "this" {
  name   = "${var.prefix}-ncc"
  region = var.region
}

# vim: ft=tf sw=2 ts=2 et
