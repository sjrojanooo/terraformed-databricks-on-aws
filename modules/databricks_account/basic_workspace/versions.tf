#
# Provider requirements for the module. Versions are pinned by the root module.

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.84"
    }
  }
}

# vim: ft=tf sw=2 ts=2 et
