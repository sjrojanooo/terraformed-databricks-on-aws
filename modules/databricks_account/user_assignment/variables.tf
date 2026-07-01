#
# Inputs for the Databricks workspace user-assignment module.

variable "workspace_id" {
  type        = string
  description = "ID of the Databricks workspace to assign users to."
}

variable "users" {
  type        = list(string)
  description = "Account user emails to assign as workspace USER. Admins need not be listed here."
  default     = []
}

variable "admins" {
  type        = list(string)
  description = "Account user emails to assign as workspace ADMIN (implicitly members)."
  default     = []
}

# vim: ft=tf sw=2 ts=2 et
