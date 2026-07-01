#
# Inputs for the identity center module. Driven by two declarative tables from the
# root (sso_users + groups); the module computes memberships and assignments.

variable "sso_users" {
  description = "Users and the groups they belong to. Users are looked up (Google-provisioned), never created."
  type = list(object({
    user_name = string
    groups    = list(string)
  }))
}

variable "groups" {
  description = "Account groups: the AWS permission sets and IIC applications each is granted."
  type = list(object({
    name            = string
    description     = string
    permission_sets = list(string)
    applications    = optional(list(string), [])
  }))
}

variable "identity_center" {
  description = "The aws_ssoadmin_instances data source (provides arns + identity_store_ids)."
  type        = any
}

variable "aws_account" {
  type        = string
  description = "AWS account id that permission sets are assigned in."
}

# vim: ft=tf sw=2 ts=2 et
