# Break and fix 1: trust policy does not match the token

The trust policy decides **who** may assume the role. When it doesn't match the GitHub token, you never get as far as the permissions policy.

## Part A: a real failure from this lab (unplanned)

### Symptom

The first workflow run failed at the `aws-actions/configure-aws-credentials@v6` step. The action retried 12 times with backoff and then gave up:

```
Assuming role with OIDC
Retry AssumeRole: attempt 1 of 12 failed: Could not assume role with OIDC: Not authorized to perform sts:AssumeRoleWithWebIdentity. Retrying after 17ms.
...
Retry AssumeRole: attempt 12 of 12 failed: Could not assume role with OIDC: Not authorized to perform sts:AssumeRoleWithWebIdentity. Retrying after 47123ms.
Retry AssumeRole: reached max retries (12); giving up.
Error: Could not assume role with OIDC: Not authorized to perform sts:AssumeRoleWithWebIdentity
```

Screenshot of the failed run: _(add to `docs/images/`, account ID blurred)_

### Diagnosis

1. The error comes from `sts:AssumeRoleWithWebIdentity`, so this is the **trust policy**, not the permissions policy. AWS gives the same generic message when the role doesn't exist or the conditions don't match, so the message alone doesn't say which.
2. I added a debug step that prints only the claims of the GitHub token (never the token itself):

   ```
   "sub": "repo:PassagewayStudio@157936225/aws-iam-oidc-lab@1479570320:ref:refs/heads/main"
   "aud": "sts.amazonaws.com"
   "repository": "PassagewayStudio/aws-iam-oidc-lab"
   "ref": "refs/heads/main"
   ```
3. The role's `:sub` condition was the classic format: `repo:PassagewayStudio/aws-iam-oidc-lab:ref:refs/heads/main`.
4. `aud`, `repository` and `ref` were correct. Only `sub` differed: GitHub's token subject included the numeric owner and repo IDs, and the trust policy used `StringEquals`, which needs an exact match.

### Fix

Added `github_owner_id` and `github_repo_id` variables so the trusted subject can be built in the ID format, and set them in `terraform.tfvars`. `terraform plan` showed 1 change (the role's trust policy), and after `apply` the workflow assumed the role.

### Takeaways

- Print the claims a token really contains instead of guessing the `sub` format.
- The ID format is safer: if a repo is deleted and re-created under the same name, it gets a new ID and cannot inherit the trust.
- Never log the token itself, since it can be used to assume the role.

## Part B: deliberate break (to do)

1. In `terraform/terraform.tfvars` set `github_branch = "release"`, then `terraform apply`.
2. Re-run the workflow on `main`. Expected: the same "Not authorized" failure, now because the `ref` no longer matches.
3. Paste the output here, then set `github_branch = "main"` again and `apply`.

```
(paste the step output from your run)
```
