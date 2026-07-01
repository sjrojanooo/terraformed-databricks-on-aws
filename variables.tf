#
#
# This file contains all the variable definitions for the base level terraform run

variable "prefix" {
  type        = string
  description = "Common prefix used for all resources to help avoid development conflicts"
}

variable "user" {
  type        = string
  description = "User identifier associated with resources, useful for development"
  default     = ""
}

variable "env" {
  type        = string
  description = "Environment name to help disambiguate resources `production` is semantically important!"
  default     = ""
}

variable "aws_region" {
  type        = string
  description = "AWS region for all resources"
  default     = "us-east-1"
}

variable "databricks_account_id" {
  type        = string
  description = <<-EOT
    Databricks account ID (accounts console). Needed as a literal to name the
    authoritative account default rule set:
    `accounts/<id>/ruleSets/default`. Not a credential.
  EOT
  default     = "<DATABRICKS_ACCOUNT_ID>"
}

# Org-specific identities wired throughout the config. Their defaults are
# placeholders -- update them here (one place) before the first init/apply and
# every consumer picks up the value via `var.*`. (The S3 state bucket is the one
# exception: backend blocks can't interpolate, so it stays a literal in
# terraform.tf + locals.tf.)

variable "aws_account_id" {
  type        = string
  description = "AWS account id resources are assigned in (e.g. Identity Center account assignments)."
  default     = "<AWS_ACCOUNT_ID>"
}

variable "github_org" {
  type        = string
  description = "GitHub organization that owns the infra repo (OIDC subject claims)."
  default     = "<GITHUB_ORG>"
}

variable "github_repo" {
  type        = string
  description = "GitHub repository name for the infra repo (OIDC subject claims)."
  default     = "<GITHUB_REPO>"
}

variable "admin_user_email" {
  type        = string
  description = "Platform admin user (SSO/Databricks). Granted account admin + workspace admin."
  default     = "<ADMIN_USER_EMAIL>"
}

variable "support_user_email" {
  type        = string
  description = "Support / bot user provisioned into Identity Center (no groups yet)."
  default     = "<SUPPORT_USER_EMAIL>"
}

variable "databricks_sso_app_arn" {
  type        = string
  description = "IIC application ARN for the Databricks SSO app that groups are assigned to."
  default     = "<DATABRICKS_APP_ARN>"
}

variable "custom_metastore_name" {
  type        = string
  description = "Optional Unity Catalog metastore name. Defaults to \"<region>-unity-catalog\" when null."
  default     = null
}

variable "databricks_profile" {
  type        = string
  description = <<-EOT
    Name of the account-level profile in ~/.databrickscfg used to authenticate
    the Databricks provider for the bootstrap apply. Must point at the accounts
    console (host=https://accounts.cloud.databricks.com) with an account admin
    identity. Create with:
      databricks auth login --account-id <ID> --host https://accounts.cloud.databricks.com --profile <name>
  EOT
  default     = "infra"
}