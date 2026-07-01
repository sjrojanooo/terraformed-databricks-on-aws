#
# Inputs for the Unity Catalog metastore assignment module.

variable "workspace_id" {
  type        = string
  description = "ID of the workspace to attach to the metastore."
}

variable "metastore_id" {
  type        = string
  description = "ID of the Unity Catalog metastore to attach the workspace to."
}

# vim: ft=tf sw=2 ts=2 et
