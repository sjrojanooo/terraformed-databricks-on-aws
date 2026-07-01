#
# GitHub Actions -> AWS via OIDC, split by trust level: pull_request runs execute
# attacker-controllable PR code, so that path gets a read-only role.
#
#   deployer -> push to production. PowerUser + scoped IAM (apply).
#   plan     -> pull_request.       ReadOnly (plan); cannot mutate real infra.
#
# Bootstrapped locally by an admin -- these roles are the credentials CI uses.
# Module: github.com/terraform-module/terraform-aws-github-oidc-provider
#
locals {
  # Managed IAM is name-prefixed; deploy.yml uses prod-, compliance.yml production-.
  # state_bucket and github_oidc_issuer live in locals.tf (cross-cutting).
  managed_role_arns = [
    "arn:aws:iam::*:role/prod-*",
    "arn:aws:iam::*:role/production-*",
  ]
  managed_policy_arns = [
    "arn:aws:iam::*:policy/prod-*",
    "arn:aws:iam::*:policy/production-*",
  ]
  managed_instance_profile_arns = [
    "arn:aws:iam::*:instance-profile/prod-*",
    "arn:aws:iam::*:instance-profile/production-*",
  ]
}

# State moves: these modules gained `count` (production gating), changing their address
# from module.github_oidc_deployer -> [0]. Migrate in place so the already-created OIDC
# provider + roles are NOT destroyed/recreated.
moved {
  from = module.github_oidc_deployer
  to   = module.github_oidc_deployer[0]
}

moved {
  from = module.github_oidc_plan
  to   = module.github_oidc_plan[0]
}

# Deploy role: push to production -> terraform apply. Owns the account-wide OIDC provider.
module "github_oidc_deployer" {
  count   = local.is_production ? 1 : 0
  source  = "terraform-module/github-oidc-provider/aws"
  version = "~> 1"

  create_oidc_provider = true
  create_oidc_role     = true

  role_name        = "${var.prefix}-github-deployer"
  role_description = "Assumed by GitHub Actions on push to `production` to apply Databricks infrastructure"

  # sub pinned to production -- no other ref can assume this role.
  repositories = [
    "${var.github_org}/${var.github_repo}:ref:refs/heads/production",
  ]

  # PowerUser excludes IAM; deployer_iam adds it back, prefix-scoped.
  oidc_role_attach_policies = [
    "arn:aws:iam::aws:policy/PowerUserAccess",
    aws_iam_policy.deployer_iam[0].arn,
  ]
}

# Plan role: pull_request -> terraform plan. Read-only; reuses the provider above.
module "github_oidc_plan" {
  count   = local.is_production ? 1 : 0
  source  = "terraform-module/github-oidc-provider/aws"
  version = "~> 1"

  create_oidc_provider = false
  oidc_provider_arn    = module.github_oidc_deployer[0].oidc_provider_arn
  create_oidc_role     = true

  role_name        = "${var.prefix}-github-plan"
  role_description = "Assumed by GitHub Actions on pull_request to run read-only `terraform plan`"

  # GitHub sets sub to repo:ORG/REPO:pull_request for these events.
  repositories = [
    "${var.github_org}/${var.github_repo}:pull_request",
  ]

  # ReadOnly covers plan; plan_state adds write to its own state prefix for locking.
  oidc_role_attach_policies = [
    "arn:aws:iam::aws:policy/ReadOnlyAccess",
    aws_iam_policy.plan_state[0].arn,
  ]
}

# IAM management PowerUser lacks, scoped to prod-*/production-* so a compromised
# deploy role cannot rewrite account-wide IAM or self-escalate to admin.
resource "aws_iam_policy" "deployer_iam" {
  count       = local.is_production ? 1 : 0
  name        = "${var.prefix}-github-deployer-iam"
  description = "Scoped IAM management for the GitHub deployer role"
  policy      = data.aws_iam_policy_document.deployer_iam.json
}

data "aws_iam_policy_document" "deployer_iam" {
  statement {
    sid    = "ManageScopedRoles"
    effect = "Allow"
    actions = [
      "iam:CreateRole",
      "iam:DeleteRole",
      "iam:GetRole",
      "iam:UpdateRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:TagRole",
      "iam:UntagRole",
      "iam:ListRoleTags",
      "iam:PutRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:GetRolePolicy",
      "iam:ListRolePolicies",
      "iam:AttachRolePolicy",
      "iam:DetachRolePolicy",
      "iam:ListAttachedRolePolicies",
      "iam:ListInstanceProfilesForRole",
    ]
    resources = local.managed_role_arns
  }

  statement {
    sid    = "ManageScopedPolicies"
    effect = "Allow"
    actions = [
      "iam:CreatePolicy",
      "iam:DeletePolicy",
      "iam:GetPolicy",
      "iam:GetPolicyVersion",
      "iam:CreatePolicyVersion",
      "iam:DeletePolicyVersion",
      "iam:ListPolicyVersions",
      "iam:TagPolicy",
      "iam:UntagPolicy",
      "iam:ListPolicyTags",
    ]
    resources = local.managed_policy_arns
  }

  statement {
    sid    = "ManageScopedInstanceProfiles"
    effect = "Allow"
    actions = [
      "iam:CreateInstanceProfile",
      "iam:DeleteInstanceProfile",
      "iam:GetInstanceProfile",
      "iam:AddRoleToInstanceProfile",
      "iam:RemoveRoleFromInstanceProfile",
      "iam:TagInstanceProfile",
      "iam:UntagInstanceProfile",
    ]
    resources = local.managed_instance_profile_arns
  }

  statement {
    sid    = "ManageGitHubOIDCProvider"
    effect = "Allow"
    actions = [
      "iam:GetOpenIDConnectProvider",
      "iam:CreateOpenIDConnectProvider",
      "iam:DeleteOpenIDConnectProvider",
      "iam:UpdateOpenIDConnectProviderThumbprint",
      "iam:AddClientIDToOpenIDConnectProvider",
      "iam:RemoveClientIDFromOpenIDConnectProvider",
      "iam:TagOpenIDConnectProvider",
      "iam:UntagOpenIDConnectProvider",
    ]
    resources = ["arn:aws:iam::*:oidc-provider/token.actions.githubusercontent.com"]
  }

  # PassRole bound to scoped roles + EC2 only -- this bound is what blocks
  # PassRole privilege escalation.
  statement {
    sid       = "PassScopedRoles"
    effect    = "Allow"
    actions   = ["iam:PassRole"]
    resources = local.managed_role_arns
    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ec2.amazonaws.com"]
    }
  }
}

# PR plan role write, limited to its own state prefix (S3 native locking).
# ReadOnlyAccess already grants read on all state.
resource "aws_iam_policy" "plan_state" {
  count       = local.is_production ? 1 : 0
  name        = "${var.prefix}-github-plan-state"
  description = "Lets the PR plan role acquire/release its Terraform state lock"
  policy      = data.aws_iam_policy_document.plan_state.json
}

data "aws_iam_policy_document" "plan_state" {
  statement {
    sid    = "RWPullRequestState"
    effect = "Allow"
    actions = [
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = ["arn:aws:s3:::${local.state_bucket}/databricks-infra/pull_requests/*"]
  }
}

# vim: ft=tf sw=2 ts=2 et
