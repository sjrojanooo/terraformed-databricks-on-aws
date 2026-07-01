#
# Inputs for the network connectivity configuration module.

variable "prefix" {
  type        = string
  description = "Common resource name prefix."
}

variable "region" {
  type        = string
  description = "AWS region for the NCC. One NCC per region, shared by the workspaces in it."
}

# vim: ft=tf sw=2 ts=2 et
