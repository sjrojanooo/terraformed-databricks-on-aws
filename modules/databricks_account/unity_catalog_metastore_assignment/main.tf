#
# Attach a workspace to a Unity Catalog metastore (per-workspace; a metastore can
# hold many such assignments).
#

resource "databricks_metastore_assignment" "this" {
  workspace_id = var.workspace_id
  metastore_id = var.metastore_id
}

# vim: ft=tf sw=2 ts=2 et
