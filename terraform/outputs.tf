output "role_arn" {
  description = "Set this as the AWS_ROLE_ARN repository variable in GitHub."
  value       = aws_iam_role.github_actions.arn
}

output "aws_region" {
  description = "Set this as the AWS_REGION repository variable in GitHub."
  value       = var.aws_region
}

output "oidc_provider_arn" {
  value = local.oidc_provider_arn
}

output "trusted_subject" {
  description = "The only GitHub token subject the trust policy accepts."
  value       = local.github_subject
}

output "allowed_parameter" {
  value = aws_ssm_parameter.allowed.name
}

output "denied_parameter" {
  value = aws_ssm_parameter.denied.name
}
