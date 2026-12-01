# AWS IAM + GitHub Actions OIDC federation (Terraform)

A GitHub Actions workflow gets temporary AWS credentials by presenting a GitHub OIDC token. No AWS access keys are stored in GitHub. The IAM role trusts exactly one repo and branch and can read exactly one SSM Parameter Store path.

**Status:** written, not yet verified. No `terraform plan/apply` and no AWS calls were run while authoring this. Tick the checklist below only as you actually do each step.

## What it builds

| Resource | Purpose |
|---|---|
| `aws_iam_openid_connect_provider` | Makes AWS trust tokens from `token.actions.githubusercontent.com` (optional, see below) |
| `aws_iam_role` + trust policy | Only `sts:AssumeRoleWithWebIdentity`, `aud = sts.amazonaws.com`, `sub = repo:OWNER/REPO:ref:refs/heads/main` |
| `aws_iam_role_policy` | `ssm:GetParameter` on `/lab/github-oidc/*` only |
| 2 x `aws_ssm_parameter` | `/lab/github-oidc/demo` (allowed) and `/lab/other/demo` (must be denied). Standard tier, free. Demo text, not secrets |

## Run it

Use a **lab / sandbox AWS account** and a short-lived or SSO login for Terraform, not keys committed anywhere.

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # set github_owner / github_repo
terraform init
terraform plan
terraform apply
terraform output role_arn
```

1. If your account already has a GitHub OIDC provider, set `create_oidc_provider = false` (only one per account is allowed; otherwise apply fails with `EntityAlreadyExists`).
2. Push this repo to GitHub. In **Settings > Secrets and variables > Actions > Variables** add `AWS_ROLE_ARN` (from the output) and `AWS_REGION`. These are variables, not secrets.
3. Actions tab > `oidc-test` > Run workflow (on `main`).

The workflow passes only if: the role is assumed, the allowed read succeeds, and both denied calls fail with an access-denied error.

## Verification checklist (done = all ticked)

- [ ] `terraform apply` succeeded
- [ ] Workflow assumed the role; `aws sts get-caller-identity` shows `assumed-role/lab-gha-oidc-demo`
- [ ] Allowed `ssm get-parameter` succeeded
- [ ] Denied `ssm get-parameter` on `/lab/other/demo` failed with AccessDenied
- [ ] Denied `ec2 describe-instances` failed
- [ ] [Break and fix 1](docs/01-break-trust-policy.md) done, real error pasted
- [ ] [Break and fix 2](docs/02-break-permissions.md) done, real error pasted
- [ ] `terraform destroy` run when finished (or deliberately kept)

## Security notes

- The `:sub` condition is what stops other repos from assuming the role. Never remove it.
- Anyone who can push to the trusted branch can use the role. Protect the branch.
- Keep `terraform.tfstate` and `terraform.tfvars` out of git (see `.gitignore`); commit `.terraform.lock.hcl`.
- The thumbprint in `main.tf` is ignored by AWS for GitHub but included for provider compatibility.

## Stretch goal (not built)

Okta to AWS federation via SAML or IAM Identity Center. Not implemented.

## Resume line

Use only after the checklist is complete:
"AWS IAM roles and GitHub Actions OIDC federation provisioned with Terraform."
