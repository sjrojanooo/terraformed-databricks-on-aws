# databricks-infrastructure

Terraform for deploying **Databricks-on-AWS**, plus the identity / bootstrap
layer that lets GitHub Actions deploy AWS and Databricks config **without static
secrets**.

> This README is a starting point — expand it as the config grows.

> ⚠️ **Before you initialize this project, replace every placeholder value.**
> Org-specific inputs (`<AWS_ACCOUNT_ID>`, `<DATABRICKS_ACCOUNT_ID>`,
> `<GITHUB_ORG>`, `<GITHUB_REPO>`, `<ADMIN_USER_EMAIL>`, `<SUPPORT_USER_EMAIL>`,
> `<DATABRICKS_APP_ARN>`) are declared **once as variables in `variables.tf`**
> with placeholder defaults — edit them there and every consumer picks the value
> up via `var.*`. The **one exception is the S3 state bucket**
> (`<TF_STATE_BUCKET>`): Terraform backend blocks can't interpolate, so it stays
> a literal you must update in **both `terraform.tf` and `locals.tf`**. Set all of
> these for your own AWS + Databricks accounts **before** running `terraform init`
> or any deploy.

### Where to get each value

| Placeholder | Where it comes from |
|---|---|
| `<AWS_ACCOUNT_ID>` | AWS console account menu (top-right), or `aws sts get-caller-identity --query Account --output text`. |
| `<AWS_REGION>` | Fixed to `us-east-1` for this config — the region where Identity Center and the Unity Catalog metastore live. Change only if you relocate both. |
| `<DATABRICKS_ACCOUNT_ID>` | Databricks **account** console (`accounts.cloud.databricks.com`) → top-right user menu → *Account ID* (a UUID). |
| `<GITHUB_ORG>` / `<GITHUB_REPO>` | Your repo URL: `github.com/<GITHUB_ORG>/<GITHUB_REPO>`. Used in the OIDC subject claims, so they must match exactly. |
| `<ADMIN_USER_EMAIL>` | The platform admin's login **as provisioned into Identity Center from Google Workspace** — the value must match the identity store `UserName`. |
| `<SUPPORT_USER_EMAIL>` | The support/bot user, likewise provisioned into Identity Center from Google. |
| `<DATABRICKS_APP_ARN>` | AWS IAM Identity Center console → **Applications** → the Databricks SSO app → *Application ARN* (`arn:aws:sso::<account>:application/ssoins-…/apl-…`). Exists only after you create that app (see manual prerequisites). |
| `<TF_STATE_BUCKET>` | The S3 bucket **you create** to hold Terraform state — it must exist before `terraform init`. |

## Manual prerequisites (configure once, in the console)

Terraform here **consumes** an identity + federation setup it does not create. Do
these by hand first, or the first apply has nothing to look up and will fail:

- **A GitHub Team (or higher) plan.** Authenticating to AWS **and** Databricks via
  GitHub Actions OIDC — the keyless CI this repo is built around — requires a
  **GitHub Team account**; the free tier does not support it for private repos.
  See [Configuring OpenID Connect in AWS](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services)
  and [Databricks GitHub OIDC](https://docs.databricks.com/aws/en/dev-tools/auth/provider-github).
- **Enable AWS IAM Identity Center in `us-east-1`.** It is region-scoped; it must
  be enabled in the same region as everything else here (`var.aws_region`). See
  [Enable IAM Identity Center](https://docs.aws.amazon.com/singlesignon/latest/userguide/enable-identity-center.html).
- **Federate Google Workspace → AWS Identity Center (SAML + SCIM).** Configure
  Google Workspace as the external SAML IdP for Identity Center, and **enable
  automatic (SCIM) provisioning** so Google pushes users into the identity store.
  Terraform looks these users up by email — it never creates them (SCIM from
  Google syncs **users only**, not groups, which is why Terraform owns the
  groups). See [Configure SAML and SCIM with Google Workspace and IAM Identity Center](https://docs.aws.amazon.com/singlesignon/latest/userguide/gs-gwp.html)
  and [Enable automatic provisioning](https://docs.aws.amazon.com/singlesignon/latest/userguide/provision-automatically.html).
- **Set up SAML SSO between Databricks and AWS Identity Center.** Create the
  Databricks application in Identity Center (IIC / unified login) so workspace
  login federates through AWS — use **SAML** (Identity Center's OIDC is not
  compatible with Databricks). This is what produces `<DATABRICKS_APP_ARN>`, which
  Terraform then assigns groups to. See
  [SSO to Databricks with AWS IAM Identity Center](https://docs.databricks.com/aws/en/security/auth/single-sign-on/aws-iam).
- **Create the S3 state bucket** (`<TF_STATE_BUCKET>`) in `us-east-1` before
  `terraform init`.

## Who runs the initial deployment

This config is **bootstrapped once, locally, by a human admin** — chicken-and-egg:
the roles and service principal it creates *are* the credentials CI uses
afterward, so CI cannot create them. The first `terraform apply` must run against
the **production** state (`TF_VAR_env=production`) by someone holding admin on
both sides.

### Prerequisites (local tooling)

Set these up once on the operator's machine before the first apply.

**1. Terraform** — pin to the version this config requires (`required_version =
"~> 1.15.7"` in `terraform.tf`; providers are locked in `.terraform.lock.hcl`).
`tfenv` keeps the right version selected per repo:

```bash
brew install tfenv
tfenv install 1.15.7
tfenv use 1.15.7
terraform version   # -> Terraform v1.15.7
```

**2. AWS CLI (SSO)** — install the CLI and configure an SSO profile for account
`<AWS_ACCOUNT_ID>` / `<AWS_REGION>`, then log in:

```bash
brew install awscli
aws configure sso        # set sso_start_url, sso_region, account <AWS_ACCOUNT_ID>, region <AWS_REGION>
aws sso login            # or: aws sso login --profile <name>
aws sts get-caller-identity   # confirm you're the admin identity
```

**3. Databricks CLI (account profile)** — install the CLI and create the
account-console profile named by `var.databricks_profile` (default `infra`) in
`~/.databrickscfg`:

```bash
brew install databricks
databricks auth login \
  --account-id <DATABRICKS_ACCOUNT_ID> \
  --host https://accounts.cloud.databricks.com \
  --profile infra
databricks account users list -p infra   # confirm the profile reaches the account
```

The resulting `~/.databrickscfg` entry should look like:

```ini
[infra]
host       = https://accounts.cloud.databricks.com
account_id = <DATABRICKS_ACCOUNT_ID>
```

### AWS requirements

The operator authenticates via `aws sso login` as an identity that can create the
account-singular resources this config manages:

- **Administrator-level access** (e.g. `AdministratorAccess`) — the apply creates
  an IAM OIDC provider, IAM roles + inline/attached policies (the GitHub deployer
  and plan roles, the Databricks cross-account role), and audit-log delivery.
  `iam:CreateOpenIDConnectProvider`, `iam:CreateRole`, `iam:PutRolePolicy`, and
  `iam:AttachRolePolicy` are the load-bearing permissions.
- **IAM Identity Center administrator** — to manage SSO groups, memberships,
  account permission-set assignments, and the Databricks IIC application
  assignment (`sso:*` / `identitystore:*`). The Identity Center instance and the
  Google-provisioned users must already exist.
- **Access to the Terraform state backend** — read/write on the `<TF_STATE_BUCKET>`
  S3 bucket (key `databricks-infra/production/terraform.tfstate`).

### Databricks requirements

The Databricks provider authenticates through the account-console profile named by
`var.databricks_profile` (default `infra`) in `~/.databrickscfg`:

- **Databricks account admin** — the profile (created in Prerequisites above) must
  point at the accounts console (`https://accounts.cloud.databricks.com`) with an
  **account-admin** identity.
- Account admin is required to create the CI service principal, grant it the
  `account_admin` SCIM role and federation policies, write the **authoritative
  account rule set**, create the Unity Catalog metastore, and configure audit log
  delivery, NCC, and network policy.
- The operator identity should already hold the grants the authoritative rule set
  enumerates (`marketplace.admin`, `billing.admin`) — that rule set is a full PUT,
  so it must mirror live state.

> **Import the authoritative rule set first.** The account default rule set in
> `databricks-oidc.tf` overwrites the entire account rule set on apply. Run
> `terraform import` on it before the first apply, or grants it doesn't enumerate
> are wiped.

After this bootstrap succeeds, subsequent changes flow through GitHub Actions
(`plan` on pull_request, `apply` on push to `production`) using OIDC — no static
secrets.

## What's here

- **GitHub Actions → AWS OIDC** (`github-oidc.tf`) — one OIDC provider and two
  roles: `*-github-deployer` (push to `production`, runs `apply`) and
  `*-github-plan` (pull_request, read-only, runs `plan`). Split by trust level
  because pull_request runs execute attacker-controllable PR code.
- **GitHub Actions → Databricks OIDC** (`databricks-oidc.tf`) — a CI service
  principal (`github-actions-databricks-infra`) with account-level OIDC
  federation, `account_admin`, and an authoritative account rule set. Workflows
  auth with `DATABRICKS_AUTH_TYPE=github-oidc`.
- **Cross-account credential** (`cross_account_credential.tf`) — the IAM role
  Databricks assumes, registered as the MWS credentials object.
- **Workspace + Unity Catalog** (`workspace.tf`, `unity_catalog.tf`) — the
  primary workspace and the shared regional metastore.
- **Account config** — audit log delivery, network connectivity (NCC), network
  policy, and Identity Center (IIC) / SSO (`audit_log_delivery.tf`,
  `network_connectivity.tf`, `network_policy.tf`, `sso.tf`).
- **`modules/`** — reusable modules for the GitHub OIDC roles, Databricks
  account resources, and Identity Center.

## Accounts & backend

- **AWS account:** `<AWS_ACCOUNT_ID>` (`<AWS_REGION>`).
- **Databricks account:** `<DATABRICKS_ACCOUNT_ID>`; provider auth
  via the `infra` profile in `~/.databrickscfg` (`var.databricks_profile`).
- **State:** S3 backend, bucket `<TF_STATE_BUCKET>`, keys under
  `databricks-infra/` (per-user, per-PR, or `production/`). No DynamoDB lock.
- **Providers:** `aws ~> 6.52`, `databricks ~> 1.97`, Terraform `~> 1.15.7`.

## Usage

Prefer the Makefile targets over raw `terraform` — the CI pipeline reuses them.

```bash
make help       # list targets
make check      # fmt -check + validate (no creds needed)
make format     # fmt -recursive
make plan       # plan into output.plan (needs `aws sso login` first)
make apply      # apply (defaults prefix to $USER for dev sandboxes)
make destroy    # tear down (non-production only)
```

Validate-only chain without credentials:

```bash
terraform fmt -recursive
terraform init -backend=false -input=false
terraform validate
```

### Environments

- **Dev sandbox** — `make apply` builds a `${prefix}-*` stack (prefix defaults to
  `$USER`); `make destroy` removes only yours.
- **Production** — `TF_VAR_env=production` gates the account-singular resources
  (OIDC provider, CI service principal, audit logs, NCC, network policy, IIC) so
  only production state manages them.

## Identity: Google IdP → AWS Identity Center → Databricks

There are two distinct identity providers, chained:

- **Google Workspace (the IdP).** Google is the source of truth for *people*. It
  provisions user accounts into the AWS IAM Identity Center identity store (via
  SCIM). Terraform **never creates or manages users** — it looks them up by
  username (`data.aws_identitystore_user`). Deleting a user is a Google-side
  action; the same login then flows through to both AWS and Databricks.
- **AWS IAM Identity Center / SSO (the access broker).** Identity Center is where
  access is granted. Terraform owns the **groups, memberships, and account +
  application assignments** — everything except the users themselves
  (`sso.tf` + `modules/identity_center`).
- **Databricks (a downstream SSO app).** The Databricks workspace federates login
  through Identity Center as an IIC application. Assigning a group to that app
  ARN is what grants its members Databricks access — no separate Databricks user
  directory to keep in sync.

### Why we assign users the way we do

- **Users are looked up, never managed.** Google owns the user lifecycle, so
  Terraform importing/creating users would fight SCIM and create drift. We
  reference users read-only and let one system (Google) own joiners/leavers.
- **Assignments target groups, not users.** Permission sets and the Databricks
  app are granted to **groups**; users get access purely by group membership
  (`sso_users[*].groups`). This keeps access role-based and auditable — you read
  a group to know who can do what, and adding a person is one membership entry,
  not N per-resource grants.
- **Declarative tables, stable keys.** The root describes two tables —
  `sso_users` (person → groups) and `sso_groups` (group → permission sets +
  apps) — and the module derives the membership/assignment graph. Everything is
  keyed by stable names (`"<user>|<group>"`), not list indices, so entries can
  be added or removed in any order without churn or reindexing.
- **Groups own their Databricks app link.** The app→group assignment lives in the
  group's `applications` field, so recreating a group re-links the Databricks app
  to the new group id automatically.
- **Production-gated.** This org-singular config is gated on
  `var.env == "production"`, so only the production state materializes the real
  identity graph; other states are a no-op.

## Notes

- This layer is **bootstrapped locally by an admin** — the roles it creates are
  the credentials CI later uses (chicken-and-egg).
- The account rule set in `databricks-oidc.tf` is **authoritative**;
  `terraform import` it before the first apply or it will wipe grants it doesn't
  enumerate.
- See `CLAUDE.md` for conventions, safety rules, and the account-singular vs
  per-user resource split.


## Pending Updates 
Users will be able to select their preferred provisioning method.

branch | description |
|------|--------- |
| main | as of today main only has the basic workspace provisioned 🟢 |
| basic | basic workspace with minimal security setup and workspace configuration 🔴 |
| firewall | workspace with AWS firewall 🔴 | 
| hub and spoke | multi workspace with hub and spoke | 
