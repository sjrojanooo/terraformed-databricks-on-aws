#
# Inputs for the network policy module.

variable "prefix" {
  type        = string
  description = "Common resource name prefix. network_policy_id is \"<prefix>-np\" and must be <= 32 chars."
}

# vim: ft=tf sw=2 ts=2 et
