#
# Account assignments: grant each group its permission sets in the account. AWS-managed
# permission sets (AdministratorAccess, etc.) are looked up by name, not managed here.
#

locals {
  # Distinct permission set names referenced across all groups.
  permission_set_names = distinct(flatten([for g in var.groups : g.permission_sets]))

  # Flatten groups x permission_sets into a stable-keyed map: "<group>|<permission_set>".
  assignments = merge([
    for g in var.groups : {
      for ps in g.permission_sets : "${g.name}|${ps}" => {
        group          = g.name
        permission_set = ps
      }
    }
  ]...)

  # Flatten groups x applications into a stable-keyed map: "<group>|<application_arn>".
  app_assignments = merge([
    for g in var.groups : {
      for app in g.applications : "${g.name}|${app}" => {
        group           = g.name
        application_arn = app
      }
    }
  ]...)
}

data "aws_ssoadmin_permission_set" "this" {
  for_each     = toset(local.permission_set_names)
  instance_arn = local.instance_arn
  name         = each.value
}

resource "aws_ssoadmin_account_assignment" "this" {
  for_each = local.assignments

  instance_arn       = local.instance_arn
  permission_set_arn = data.aws_ssoadmin_permission_set.this[each.value.permission_set].arn
  principal_id       = aws_identitystore_group.this[each.value.group].group_id
  principal_type     = "GROUP"
  target_id          = var.aws_account
  target_type        = "AWS_ACCOUNT"
}

# Assign groups to IIC applications (e.g. the Databricks SSO app). The app must exist
# and require assignment; the app ARN comes from the group's `applications` field.
resource "aws_ssoadmin_application_assignment" "this" {
  for_each = local.app_assignments

  application_arn = each.value.application_arn
  principal_id    = aws_identitystore_group.this[each.value.group].group_id
  principal_type  = "GROUP"
}

# vim: ft=tf sw=2 ts=2 et
