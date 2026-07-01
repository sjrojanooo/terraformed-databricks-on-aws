#
# Outputs from the Unity Catalog metastore module.

output "metastore_id" {
  description = "Metastore id (created or looked up)."
  value       = var.metastore_exists ? data.databricks_metastore.this[0].id : databricks_metastore.this[0].id
}

# vim: ft=tf sw=2 ts=2 et
