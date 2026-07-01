#
# Account-wide audit log delivery (shared). One configuration covers every workspace
# in the account. Always created and managed here; to adopt a pre-existing config on
# another account, `terraform import` it rather than toggling a flag.
#
module "audit_log_delivery" {
  count  = local.is_production ? 1 : 0
  source = "./modules/databricks_account/audit_log_delivery"

  prefix                = var.prefix
  databricks_account_id = var.databricks_account_id
}

# vim: ft=tf sw=2 ts=2 et
