#
# Outputs from the identity center module.

output "group_ids" {
  description = "Map of group display name -> group id."
  value       = { for k, g in aws_identitystore_group.this : k => g.group_id }
}

# vim: ft=tf sw=2 ts=2 et
