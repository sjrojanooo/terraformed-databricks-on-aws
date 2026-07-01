#
# Unity Catalog metastore -- regional and one-per-region, shared by all workspaces
# in the region. Follows the SRA pattern: create it when absent, look it up when it
# already exists, so we never violate the one-per-region rule.
#

# Only runs when a metastore already exists in the region.
data "databricks_metastore" "this" {
  count  = var.metastore_exists ? 1 : 0
  region = var.region
}

# Only runs when no metastore exists in the region yet.
resource "databricks_metastore" "this" {
  count         = var.metastore_exists ? 0 : 1
  name          = coalesce(var.custom_metastore_name, "${var.region}-unity-catalog")
  region        = var.region
  force_destroy = var.force_destroy
}

# vim: ft=tf sw=2 ts=2 et
