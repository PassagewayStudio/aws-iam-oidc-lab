# AWS IAM + GitHub Actions OIDC federation (Terraform)

A GitHub Actions workflow gets temporary AWS credentials by presenting a GitHub OIDC token. No AWS access keys are stored in GitHub. The IAM role trusts exactly one repo and branch and can read exactly one SSM Parameter Store path.

**Status:** applied and verified on a real AWS account (see "Verified results"). The deliberate break-and-fix exercises are still being done; tick the checklist below only as you actually do each step.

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

- [x] `terraform apply` succeeded
- [x] Workflow assumed the role; `aws sts get-caller-identity` shows `assumed-role/lab-gha-oidc-demo`
- [x] Allowed `ssm get-parameter` succeeded
- [x] Denied `ssm get-parameter` on `/lab/other/demo` failed with AccessDenied
- [x] Denied `ec2 describe-instances` failed (UnauthorizedOperation)
- [x] A real trust-policy failure was diagnosed and fixed ([docs/01, part A](docs/01-break-trust-policy.md))
- [x] Deliberate trust-policy break done ([docs/01, part B](docs/01-break-trust-policy.md)), real error pasted
- [x] Trust policy restored to `main` and workflow passes again after the break
- [x] [Break and fix 2](docs/02-break-permissions.md) done, real errors pasted (narrow policy and over-broad policy)
- [ ] [Break and fix 2](docs/02-break-permissions.md) done, real error pasted
- [x] Lab deliberately kept running in the sandbox account (`terraform destroy` removes everything)

## Verified results (account ID redacted)

```
aws sts get-caller-identity
  "Arn": "arn:aws:sts::<ACCOUNT_ID>:assumed-role/lab-gha-oidc-demo/gha-oidc-lab"

aws ssm get-parameter --name /lab/github-oidc/demo
  Hello from the allowed path. If the workflow printed this, the role works.

aws ssm get-parameter --name /lab/other/demo
  AccessDeniedException ... not authorized to perform: ssm:GetParameter on resource:
  arn:aws:ssm:us-east-1:<ACCOUNT_ID>:parameter/lab/other/demo
  because no identity-based policy allows the ssm:GetParameter action

aws ec2 describe-instances
  UnauthorizedOperation ... not authorized to perform: ec2:DescribeInstances
  because no identity-based policy allows the ec2:DescribeInstances action
```

## What broke

The first run failed with `Not authorized to perform sts:AssumeRoleWithWebIdentity`. GitHub's token `sub` claim included numeric owner and repo IDs (`repo:OWNER@ID/REPO@ID:ref:...`), while the trust policy expected the classic `repo:OWNER/REPO:ref:...`. A debug step that printed the token's claims showed the mismatch, and adding the IDs to the trust policy fixed it. Details: [docs/01](docs/01-break-trust-policy.md).

## Security notes

- The `:sub` condition is what stops other repos from assuming the role. Never remove it.
- Anyone who can push to the trusted branch can use the role. Protect the branch. While the lab stays deployed, the role can only read `/lab/github-oidc/*` and holds no long-lived keys.
- Keep `terraform.tfstate` and `terraform.tfvars` out of git (see `.gitignore`); commit `.terraform.lock.hcl`.
- The thumbprint in `main.tf` is ignored by AWS for GitHub but included for provider compatibility.

## Stretch goal (not built)

Okta to AWS federation via SAML or IAM Identity Center. Not implemented.

## Resume line

Use only after the checklist is complete:
"AWS IAM roles and GitHub Actions OIDC federation provisioned with Terraform."
