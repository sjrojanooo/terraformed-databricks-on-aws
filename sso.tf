#
# AWS IAM Identity Center (SSO). Declarative: describe users (and their groups) and
# groups (and their permission sets); the identity_center module builds the membership
# and assignment graph. Google Workspace provisions the users (looked up, never managed);
# Terraform owns groups, memberships, and account assignments.
#
# Gated on `var.env == "production"` so this org-singular config only materializes in the
# production state (and is a no-op everywhere else).
#

data "aws_ssoadmin_instances" "this" {}

locals {
  # Append-only is NOT required here: memberships/imports are keyed by stable names,
  # not list indices.
  sso_users = var.env == "production" ? [
    {
      user_name = var.admin_user_email
      groups    = ["Administrators"]
    },
    {
      # Future AI / support bot. No group yet -- scoped permissions added later.
      user_name = var.support_user_email
      groups    = []
    },
  ] : []

  sso_groups = var.env == "production" ? [
    {
      name            = "Administrators"
      description     = "AWS Platform Admins"
      permission_sets = ["AdministratorAccess"]
      applications    = [local.databricks_app_arn]
    },
  ] : []

  # Databricks SSO app (IIC catalog). Wired to groups via the `applications` field above;
  # the module owns the app->group assignment so the new group id re-links automatically.
  databricks_app_arn = var.databricks_sso_app_arn
}

module "identity_center" {
  source = "./modules/identity_center"

  sso_users       = local.sso_users
  groups          = local.sso_groups
  aws_account     = var.aws_account_id
  identity_center = data.aws_ssoadmin_instances.this
}

# vim: ft=tf sw=2 ts=2 et
