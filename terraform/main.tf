provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "aws-iam-oidc-lab"
      ManagedBy = "terraform"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  oidc_host = "token.actions.githubusercontent.com"

  # The "sub" claim GitHub puts in the token for a workflow run on a branch.
  # The trust policy below accepts ONLY this exact value.
  github_use_ids = var.github_owner_id != null && var.github_repo_id != null
  github_subject = (
    local.github_use_ids
    ? "repo:${var.github_owner}@${var.github_owner_id}/${var.github_repo}@${var.github_repo_id}:ref:refs/heads/${var.github_branch}"
    : "repo:${var.github_owner}/${var.github_repo}:ref:refs/heads/${var.github_branch}"
  )

  # The role may read parameters under this path and nothing else.
  allowed_param_path = "/lab/github-oidc"
  denied_param_name  = "/lab/other/demo"

  oidc_provider_arn = (
    var.create_oidc_provider
    ? aws_iam_openid_connect_provider.github[0].arn
    : data.aws_iam_openid_connect_provider.github[0].arn
  )
}

# ---------------------------------------------------------------------------
# GitHub as an OIDC identity provider (so no long-lived AWS keys are needed)
# ---------------------------------------------------------------------------

resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 1 : 0

  url            = "https://${local.oidc_host}"
  client_id_list = ["sts.amazonaws.com"]

  # AWS no longer verifies GitHub's certificate by thumbprint (it trusts GitHub's root CAs),
  # so this value is ignored for GitHub. It is set because some provider versions still
  # require the argument.
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 0 : 1

  url = "https://${local.oidc_host}"
}

# ---------------------------------------------------------------------------
# Trust policy: WHO may assume the role
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "trust" {
  statement {
    sid     = "GitHubActionsOidc"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    # The token must be minted for AWS STS...
    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    # ...and must come from this repository, on this branch. Without this condition,
    # ANY GitHub repository in the world could assume the role.
    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = [local.github_subject]
    }
  }
}

resource "aws_iam_role" "github_actions" {
  name                 = "${var.name_prefix}-oidc-demo"
  description          = "Assumed by GitHub Actions (${var.github_owner}/${var.github_repo}, branch ${var.github_branch}) via OIDC. Can read one SSM path only."
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
}

# ---------------------------------------------------------------------------
# Permissions policy: WHAT the role may do (least privilege)
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "permissions" {
  statement {
    sid       = "ReadDemoParametersOnly"
    effect    = "Allow"
    actions   = ["ssm:GetParameter"]
    resources = ["arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${local.allowed_param_path}/*"]
  }
}

resource "aws_iam_role_policy" "permissions" {
  name   = "read-demo-parameters"
  role   = aws_iam_role.github_actions.id
  policy = data.aws_iam_policy_document.permissions.json
}

# ---------------------------------------------------------------------------
# Test data: one parameter the role CAN read, one it must NOT be able to read.
# Values are harmless demo text, not secrets.
# ---------------------------------------------------------------------------

resource "aws_ssm_parameter" "allowed" {
  name  = "${local.allowed_param_path}/demo"
  type  = "String"
  value = "Hello from the allowed path. If the workflow printed this, the role works."
}

resource "aws_ssm_parameter" "denied" {
  name  = local.denied_param_name
  type  = "String"
  value = "The OIDC role must NOT be able to read this."
}
