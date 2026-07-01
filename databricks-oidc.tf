#
# CI service principal + GitHub Actions OIDC federation (no client secret in CI;
# workflows use DATABRICKS_AUTH_TYPE=github-oidc).
#
# Account-level resources: bootstrap provider auth is an account-admin profile in
# ~/.databrickscfg, created once via `databricks auth login --account-id ...`.
# https://docs.databricks.com/aws/en/dev-tools/auth/provider-github
#
provider "databricks" {
  profile = var.databricks_profile
}

resource "databricks_service_principal" "github_ci" {
  count        = local.is_production ? 1 : 0
  display_name = "github-actions-databricks-infra"
}

# account_admin is a SCIM role, not a rule-set grant -- separate resource by API.
resource "databricks_service_principal_role" "github_ci_account_admin" {
  count                = local.is_production ? 1 : 0
  service_principal_id = databricks_service_principal.github_ci[0].id
  role                 = "account_admin"
}

# Authoritative: this PUTs the entire account rule set on apply. Every grant the
# account should keep must live here or it is dropped. User grants below mirror
# live state; the SP's marketplace.admin is the only addition.
resource "databricks_access_control_rule_set" "account" {
  count = local.is_production ? 1 : 0
  name  = "accounts/${var.databricks_account_id}/ruleSets/default"

  grant_rules {
    principals = [
      "users/${var.admin_user_email}",
      databricks_service_principal.github_ci[0].acl_principal_id,
    ]
    role = "roles/marketplace.admin"
  }

  grant_rules {
    principals = ["users/${var.admin_user_email}"]
    role       = "roles/billing.admin"
  }
}

# production branch -> SP.
resource "databricks_service_principal_federation_policy" "github_production" {
  count                = local.is_production ? 1 : 0
  service_principal_id = databricks_service_principal.github_ci[0].id
  policy_id            = "github-actions-production"
  description          = "GitHub Actions OIDC - ${var.github_org}/${var.github_repo} production branch"

  oidc_policy = {
    issuer        = local.github_oidc_issuer
    subject_claim = "sub"
    subject       = "repo:${var.github_org}/${var.github_repo}:ref:refs/heads/production"
    # audiences omitted -> defaults to account id.
  }
}

# pull_request -> SP (workflow keeps these runs plan-only).
resource "databricks_service_principal_federation_policy" "github_pull_request" {
  count                = local.is_production ? 1 : 0
  service_principal_id = databricks_service_principal.github_ci[0].id
  policy_id            = "github-actions-pull-request"
  description          = "GitHub Actions OIDC - ${var.github_org}/${var.github_repo} pull_request"

  oidc_policy = {
    issuer        = local.github_oidc_issuer
    subject_claim = "sub"
    subject       = "repo:${var.github_org}/${var.github_repo}:pull_request"
  }
}

# vim: ft=tf sw=2 ts=2 et
