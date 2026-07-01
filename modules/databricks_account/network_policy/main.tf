#
# Account-level network policy for serverless compute. Permissive by design: egress and
# public ingress are both FULL_ACCESS, so it blocks no users. Created once (account-level)
# and attached per-workspace via databricks_workspace_network_option.
#
# To tighten later, switch egress to RESTRICTED_ACCESS with an allowlist -- and consider
# policy_enforcement.enforcement_mode = "DRY_RUN" first to observe (log) before blocking.
#
resource "databricks_account_network_policy" "this" {
  network_policy_id = "${var.prefix}-np" # must be <= 32 characters

  egress = {
    network_access = {
      restriction_mode = "FULL_ACCESS"
    }
  }

  ingress = {
    public_access = {
      restriction_mode = "FULL_ACCESS"
    }
  }
}

# vim: ft=tf sw=2 ts=2 et
