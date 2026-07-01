#
# Inputs for the per-workspace module (root storage + customer-managed VPC + workspace).

variable "prefix" {
  type        = string
  description = "Common resource name prefix (shared across the account)."
}

variable "workspace_name" {
  type        = string
  description = "Per-workspace discriminator. Keeps bucket and storage-config names unique across workspace instances (S3 bucket names are globally unique)."
}

variable "databricks_account_id" {
  type        = string
  description = "Databricks account ID that owns the storage configuration."
}

variable "force_destroy" {
  type        = bool
  description = "Allow Terraform to delete a non-empty root bucket on destroy. Default false (the bucket holds workspace data)."
  default     = false
}

variable "region" {
  type        = string
  description = "AWS region for the workspace VPC and the Databricks workspace."
}

variable "credentials_id" {
  type        = string
  description = "Databricks MWS credentials id (the shared cross-account credential created at root)."
}

variable "metastore_id" {
  type        = string
  description = "Unity Catalog metastore id (shared, regional) to assign this workspace to."
}

variable "users" {
  type        = list(string)
  description = "Emails to assign as workspace USER (must already exist in Databricks via SSO/JIT). Admins need not be listed here."
  default     = []
}

variable "admins" {
  type        = list(string)
  description = "Emails to assign as workspace ADMIN on this workspace (independent of other workspaces)."
  default     = []
}

variable "cidr_block" {
  type        = string
  description = "CIDR for the workspace VPC. Public/private subnets are derived from it via cidrsubnet."
  default     = "10.0.0.0/18"
}

variable "enable_interface_endpoints" {
  type        = bool
  description = "Create STS + Kinesis interface VPC endpoints (~$15/mo each). Optional with NAT; the free S3 gateway endpoint is always created."
  default     = false
}

# vim: ft=tf sw=2 ts=2 et
