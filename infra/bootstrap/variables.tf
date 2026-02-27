variable "s3_bucket_name" {
  description = "Name of the S3 bucket for Terraform remote state"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository in 'owner/repo' format (used for OIDC trust policy)"
  type        = string
}

variable "tag_project" {
  description = "Project tag value used for resource naming and tagging"
  type        = string
}
