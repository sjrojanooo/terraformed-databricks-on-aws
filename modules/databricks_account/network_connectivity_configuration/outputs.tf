#
# Outputs from the network connectivity configuration module.

output "ncc_id" {
  description = "NCC id (bind to a workspace with databricks_mws_ncc_binding)."
  value       = databricks_mws_network_connectivity_config.this.network_connectivity_config_id
}

# vim: ft=tf sw=2 ts=2 et
