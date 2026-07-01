#
# Configure Terraform itself

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.52"
    }
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.97"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.14"
    }
  }

  required_version = "~> 1.15.7"
  backend "s3" {
    # Only enable the development backend for local user-specified development
    bucket = "<TF_STATE_BUCKET>"
    region = "us-east-1"
  }

}

provider "aws" {
  region = var.aws_region

  default_tags { # ✅ provider config goes here
    tags = {
      Project   = "databricks-platform"
      ManagedBy = "terraform"
      Owner     = "platform-team"
    }
  }
}


# vim: ft=tf sw=2 ts=2 et