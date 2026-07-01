#
# Users, groups, and group memberships. Google provisions the users into the
# identity store (looked up here, never managed); Terraform owns the groups and
# the membership graph derived from var.sso_users.
#

locals {
  identity_store_id = tolist(var.identity_center.identity_store_ids)[0]
  instance_arn      = tolist(var.identity_center.arns)[0]

  groups_by_name = { for g in var.groups : g.name => g }

  # Flatten sso_users x groups into a stable-keyed membership map: "<user>|<group>".
  memberships = merge([
    for u in var.sso_users : {
      for g in u.groups : "${u.user_name}|${g}" => {
        user_name = u.user_name
        group     = g
      }
    }
  ]...)
}

# Users -- looked up by username (Google owns their lifecycle), referenced for membership.
data "aws_identitystore_user" "this" {
  for_each          = { for u in var.sso_users : u.user_name => u }
  identity_store_id = local.identity_store_id

  alternate_identifier {
    unique_attribute {
      attribute_path  = "UserName"
      attribute_value = each.value.user_name
    }
  }
}

# Groups -- managed (existing ones imported from the root).
resource "aws_identitystore_group" "this" {
  for_each          = local.groups_by_name
  identity_store_id = local.identity_store_id
  display_name      = each.value.name
  description       = each.value.description
}

# Memberships -- derived from sso_users; group and member resolved by name.
resource "aws_identitystore_group_membership" "this" {
  for_each          = local.memberships
  identity_store_id = local.identity_store_id
  group_id          = aws_identitystore_group.this[each.value.group].group_id
  member_id         = data.aws_identitystore_user.this[each.value.user_name].user_id
}

# vim: ft=tf sw=2 ts=2 et
