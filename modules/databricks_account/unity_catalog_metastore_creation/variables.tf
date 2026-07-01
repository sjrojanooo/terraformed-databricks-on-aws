#
# Inputs for the Unity Catalog metastore module.

variable "region" {
  type        = string
  description = "AWS region for the metastore (one metastore per region per account)."
}

variable "metastore_exists" {
  type        = bool
  description = "Set true if a metastore already exists in this region (look it up instead of creating). False creates one."
  default     = false
}

variable "custom_metastore_name" {
  type        = string
  description = "Optional metastore name. Defaults to \"<region>-unity-catalog\" when null."
  default     = null
}

variable "force_destroy" {
  type        = bool
  description = "Allow destroying the metastore even if it contains catalogs. Default false (a metastore holds all catalogs in the region)."
  default     = false
}

# vim: ft=tf sw=2 ts=2 et
