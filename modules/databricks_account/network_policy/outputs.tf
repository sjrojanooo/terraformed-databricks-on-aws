#
# Outputs from the network policy module.

output "network_policy_id" {
  description = "Network policy id (attach to a workspace via databricks_workspace_network_option)."
  value       = databricks_account_network_policy.this.network_policy_id
}

# vim: ft=tf sw=2 ts=2 et
