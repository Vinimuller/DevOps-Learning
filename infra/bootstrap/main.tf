terraform {
  # First terraform bootstrap run uses local state until migrated to S3
  # For first run, comment the "s3" block below and run: terraform init and terraform apply
  # After running apply, uncomment "s3" block and run: terraform init -migrate-state
  
  /*
  backend "s3" {
    bucket  = "s3-bucket-name-placeholder" # Replace with the bucket name output by the bootstrap module
    key     = "bootstrap/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
  }
  */
}

locals {
  region         = "us-east-1"
  tag_deployment = "terraform"
  ecr_repository_arn = "arn:aws:ecr:${local.region}:${data.aws_caller_identity.current.account_id}:repository/*"
}

data "aws_caller_identity" "current" {}

provider "aws" {
  region = local.region
}

# S3 bucket for Terraform remote state
resource "aws_s3_bucket" "terraform_state" {
  bucket = var.s3_bucket_name

  tags = {
    project    = var.tag_project,
    deployment = local.tag_deployment
  }
}

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

# OIDC Identity Provider — trusts GitHub Actions tokens
resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]

  tags = {
    project    = var.tag_project,
    deployment = local.tag_deployment
  }
}

# IAM Role assumed by the Terraform infra pipeline
resource "aws_iam_role" "gh_actions_infra" {
  name = "gh-actions-role-${var.tag_project}-deployInfra"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = aws_iam_openid_connect_provider.github.arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringLike = {
          "token.actions.githubusercontent.com:sub" = "repo:${var.github_repo}:*"
        }
      }
    }]
  })

  tags = {
    project    = var.tag_project,
    deployment = local.tag_deployment
  }
}

# PowerUserAccess covers all AWS services except IAM
resource "aws_iam_role_policy_attachment" "gh_actions_infra_power_user" {
  role       = aws_iam_role.gh_actions_infra.name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

# IAM permissions needed by Terraform to manage EC2 instance profiles and roles
resource "aws_iam_role_policy" "gh_actions_infra_iam" {
  name = "terraform-iam-management"
  role = aws_iam_role.gh_actions_infra.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "iam:CreateRole",
        "iam:DeleteRole",
        "iam:GetRole",
        "iam:TagRole",
        "iam:UntagRole",
        "iam:AttachRolePolicy",
        "iam:DetachRolePolicy",
        "iam:ListAttachedRolePolicies",
        "iam:ListRolePolicies",
        "iam:CreateInstanceProfile",
        "iam:DeleteInstanceProfile",
        "iam:GetInstanceProfile",
        "iam:AddRoleToInstanceProfile",
        "iam:RemoveRoleFromInstanceProfile",
        "iam:ListInstanceProfilesForRole",
        "iam:PassRole"
      ]
      Resource = "*"
    }]
  })

}

# IAM Role assumed by the api deploy pipeline
resource "aws_iam_role" "gh_actions_deploy" {
  name = "gh-actions-${var.tag_project}-deployApi"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = aws_iam_openid_connect_provider.github.arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringLike = {
          "token.actions.githubusercontent.com:sub" = "repo:${var.github_repo}:*"
        }
      }
    }]
  })

  tags = {
    project    = var.tag_project,
    deployment = local.tag_deployment
  }
}

# ECR push permissions for the api deploy pipeline
resource "aws_iam_role_policy" "gh_actions_deploy_ecr" {
  name = "ecr-push"
  role = aws_iam_role.gh_actions_deploy.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
          "ecr:BatchGetImage"
        ]
        Resource = local.ecr_repository_arn
      }
    ]
  })
}
