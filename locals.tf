#
# Shared local values for the bootstrap root module. File-specific locals (e.g.
# the managed IAM name-prefix ARNs in github-oidc.tf) stay colocated with the
# resources that use them; only cross-cutting values live here.

locals {
  # S3 state backend bucket name (see terraform.tf). Kept as a local because
  # backend blocks can't interpolate and an aws_s3_bucket data source would still
  # need the literal name -- this is the single in-config source of truth.
  state_bucket = "<TF_STATE_BUCKET>"

  # GitHub Actions OIDC token issuer.
  github_oidc_issuer = "https://token.actions.githubusercontent.com"

  # Account-singular resources (OIDC provider, CI service principal, account rule set,
  # metastore, audit log, NCC, network policy) are managed only in the production state.
  # A non-production apply creates none of them, so it cannot clobber production.
  is_production = var.env == "production"
}

# vim: ft=tf sw=2 ts=2 et
