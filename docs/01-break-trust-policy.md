# Break and fix 1: wrong subject in the trust policy

**Goal:** see what a failed OIDC federation looks like and how to diagnose it.

## Break it

1. In `terraform/terraform.tfvars` set `github_branch = "release"` (a branch the workflow does not run from).
2. `terraform apply`. Only the role's trust policy changes.
3. Re-run the `oidc-test` workflow on `main`.

## Expected symptom

The `Assume AWS role` step fails. Paste the real error here:

```
(paste the step output from your run)
```

## Diagnose

- The error is raised by `sts:AssumeRoleWithWebIdentity`, so the problem is the **trust policy**, not the permissions policy.
- Compare the token's `sub` claim (workflow run on `main` = `repo:OWNER/REPO:ref:refs/heads/main`) with the `:sub` condition on the role: `terraform output trusted_subject`.
- Also check `:aud` is `sts.amazonaws.com`, and that the OIDC provider ARN in the principal matches the account.

## Fix

Set `github_branch = "main"` again and `terraform apply`. Re-run the workflow.

## Result after fix

```
(paste aws sts get-caller-identity output)
```
