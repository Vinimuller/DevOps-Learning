output "state_bucket_name" {
  description = "S3 bucket name for Terraform remote state"
  value       = aws_s3_bucket.terraform_state.id
}

output "infra_role_arn" {
  description = "ARN of the IAM role assumed by the Terraform infra pipeline"
  value       = aws_iam_role.gh_actions_infra.arn
}

output "deploy_role_arn" {
  description = "ARN of the IAM role assumed by the app deploy pipeline"
  value       = aws_iam_role.gh_actions_deploy.arn
}
