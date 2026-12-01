variable "aws_region" {
  description = "Region for the SSM test parameters and the region the workflow uses."
  type        = string
  default     = "us-east-1"
}

variable "github_owner" {
  description = "GitHub user or organization that owns the repository allowed to assume the role."
  type        = string
  default     = "PassagewayStudio"
}

variable "github_repo" {
  description = "Name of the one repository whose workflows may assume the role."
  type        = string
  default     = "aws-iam-oidc-lab"
}

variable "github_owner_id" {
  description = "Numeric GitHub owner ID, for the ID-style token subject."
  type        = string
  default     = null
}

variable "github_repo_id" {
  description = "Numeric GitHub repository ID, for the ID-style token subject."
  type        = string
  default     = null
}

variable "github_branch" {
  description = "The one branch allowed to assume the role. Pushes to this branch can use the role, so protect it."
  type        = string
  default     = "main"
}

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
  default     = "lab-gha"
}

variable "create_oidc_provider" {
  description = <<-EOT
    An AWS account can have only ONE IAM OIDC provider for token.actions.githubusercontent.com.
    Leave true on a fresh account. Set false if one already exists (the apply fails with
    EntityAlreadyExists otherwise); the existing provider is then looked up instead of created.
  EOT
  type        = bool
  default     = true
}
