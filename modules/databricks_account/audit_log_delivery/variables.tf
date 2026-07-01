#
# Inputs for the audit log delivery module.

variable "prefix" {
  type        = string
  description = "Common resource name prefix."
}

variable "databricks_account_id" {
  type        = string
  description = "Databricks account ID that owns the log-delivery configuration."
}

variable "aws_assume_partition" {
  type        = string
  description = "AWS partition for the assume-role and bucket policies. `aws` for commercial regions."
  default     = "aws"
}

variable "force_destroy" {
  type        = bool
  description = "Allow Terraform to delete a non-empty audit-log bucket on destroy. Default false."
  default     = false
}

# vim: ft=tf sw=2 ts=2 et
