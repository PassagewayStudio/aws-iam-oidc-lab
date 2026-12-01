# Break and fix 2: permissions too narrow (and why the deny test matters)

**Goal:** tell apart a *trust* failure (cannot assume the role) from a *permissions* failure (role assumed, action denied).

## Break it

1. In `main.tf`, change the allowed resource to `parameter/lab/nothing/*`.
2. `terraform apply`, re-run the workflow.

## Expected symptom

`Assume AWS role` and `sts get-caller-identity` succeed. The **allowed call** step now fails. Paste the real error:

```
(paste the step output)
```

## Diagnose

- Assuming the role worked, so trust is fine.
- The error names the role session, the action (`ssm:GetParameter`) and the resource ARN that was denied. Compare that ARN with the policy's `resources`.

## Fix

Restore `parameter${local.allowed_param_path}/*`, `terraform apply`, re-run.

## Bonus: the opposite mistake

Temporarily set `actions = ["ssm:*"]` and `resources = ["*"]`. The denied-call steps now fail with "expected AccessDenied but the call succeeded". That is the workflow catching over-broad permissions. Revert afterwards.
