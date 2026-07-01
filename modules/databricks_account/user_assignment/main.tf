#
# Assign account users to a Databricks workspace (per-workspace). `admins` get ADMIN,
# `users` get USER; an admin is implicitly a member, so they need not also be listed in
# `users`. Looked up at the account level (they exist via SSO/JIT), never created here.
#

locals {
  # Admins are members too -- union the two lists, admin permission wins.
  members          = toset(concat(var.users, var.admins))
  user_permissions = { for u in local.members : u => contains(var.admins, u) ? "ADMIN" : "USER" }
}

data "databricks_user" "this" {
  for_each  = local.members
  user_name = each.value
}

resource "databricks_mws_permission_assignment" "this" {
  for_each = local.user_permissions

  workspace_id = var.workspace_id
  principal_id = data.databricks_user.this[each.key].id
  permissions  = [each.value]

  lifecycle {
    ignore_changes = [principal_id]
  }
}

# vim: ft=tf sw=2 ts=2 et
