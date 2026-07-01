#
# Databricks cross-account IAM role. Lets the Databricks control plane launch
# EC2 (clusters) into a customer-managed VPC in this account.
#
# Trust + permissions come from the Databricks provider's computational data
# sources, so nothing is hardcoded: the assume-role policy bakes in the Databricks
# AWS principal (414351767826 for the `aws` partition) and GovCloud branching,
# gated by our account id as the STS external id.
#
# policy_type = "customer" -> reusable across workspaces. `restricted` would lock
# this role to one VPC/security group (which don't exist in this repo yet).
#

# STS trust policy: trust the Databricks AWS account, scoped by our external id.
data "databricks_aws_assume_role_policy" "cross_account" {
  external_id = var.databricks_account_id
}

resource "aws_iam_role" "cross_account" {
  name               = "${var.prefix}-primary-crossaccount"
  description        = "Databricks cross-account role: launch EC2 into a customer-managed VPC"
  assume_role_policy = data.databricks_aws_assume_role_policy.cross_account.json

  tags = {
    Name = "${var.prefix}-primary-crossaccount"
  }
}

# Permission policy for a customer-managed VPC.
data "databricks_aws_crossaccount_policy" "cross_account" {
  policy_type = "customer"
}

# Inline (not a managed policy): 1:1 with the role, and the deployer role's
# iam:PutRolePolicy is already scoped to prod-* roles in github-oidc.tf.
resource "aws_iam_role_policy" "cross_account" {
  name   = "${var.prefix}-primary-crossaccount-policy"
  role   = aws_iam_role.cross_account.id
  policy = data.databricks_aws_crossaccount_policy.cross_account.json
}

# Let the role + policy propagate through IAM before Databricks validates them.
# Databricks assumes the role at registration time; without this wait it races
# IAM consistency and fails with "please use a valid cross account IAM role".
resource "time_sleep" "role_propagation" {
  depends_on      = [aws_iam_role_policy.cross_account]
  create_duration = "10s"
}

# Register the role with the Databricks account as a credentials object that
# workspaces reference. Shared across all workspaces. Uses the default
# account-level provider (infra profile); account_id is deprecated on this
# resource -- it comes from the provider host.
resource "databricks_mws_credentials" "cross_account" {
  credentials_name = "${var.prefix}-primary-creds"
  role_arn         = aws_iam_role.cross_account.arn

  depends_on = [time_sleep.role_propagation]
}

# vim: ft=tf sw=2 ts=2 et
