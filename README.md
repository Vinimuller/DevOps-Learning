# CI/CD Pipeline — Terraform + AWS + GitHub Actions

## Overview

Small project that I've made to practice and document my recent DevOps learnings :)

This project uses Terraform to manage AWS infrastructure with separate `dev` and `prod` environments. Docker images are built and pushed to ECR, then deployed to EC2. GitHub Actions handles automation via two independent pipelines: one for infrastructure, one for the application.

---

## Folder Structure

```
project-root/
├── app/
│   └── Dockerfile
│
├── terraform/
│   ├── bootstrap/
│   │   ├── main.tf               # S3 bucket, OIDC provider, IAM role
│   │   ├── variables.tf
│   │   ├── outputs.tf            # role ARN (used in GH Actions workflows)
│   │   └── terraform.tfstate     # local state — committed until migrated to S3
│   │
│   ├── environments/
│   │   ├── dev/
│   │   │   ├── main.tf           # calls modules, backend key = "dev/terraform.tfstate"
│   │   │   ├── variables.tf
│   │   │   ├── outputs.tf
│   │   │   └── terraform.tfvars
│   │   └── prod/
│   │       ├── main.tf           # calls modules, backend key = "prod/terraform.tfstate"
│   │       ├── variables.tf
│   │       ├── outputs.tf
│   │       └── terraform.tfvars
│   │
│   └── modules/
│       ├── ec2/
│       │   ├── main.tf
│       │   ├── variables.tf
│       │   └── outputs.tf
│       └── ecr/
│           ├── main.tf
│           ├── variables.tf
│           └── outputs.tf
│
├── .github/
│   └── workflows/
│       ├── infra-dev.yml         # triggers on push to dev/main branch
│       ├── infra-prod.yml        # triggers on release tag or manual approval
│       ├── deploy-dev.yml
│       └── deploy-prod.yml
│
├── .gitignore
└── README.md
```

---

## Layers and Ownership

There are three distinct layers. Each depends on the previous one being stable before it runs.

```
Bootstrap → Infra Pipeline → App Pipeline
```

| Layer | Manages | Run by |
|---|---|---|
| Bootstrap | S3 bucket, OIDC provider, IAM role for GH actions | Manually, once |
| Infra pipeline | ECR repos, EC2, security groups | GitHub Actions |
| App pipeline | Docker build, ECR push, EC2 deploy | GitHub Actions |

---

## Bootstrap

Bootstrap solves the chicken-and-egg problem: Terraform needs an S3 bucket to store state, but you can't use Terraform to create that bucket before state exists somewhere.

**What it creates:**
- S3 bucket for remote tfstate (with versioning enabled)
- AWS OIDC Identity Provider (trusts GitHub's tokens)
- IAM Role that GitHub Actions assumes via OIDC

**How to run it:**
```bash
cd terraform/bootstrap
terraform init    # uses local state
terraform apply
```

After apply, copy the `github_actions_role_arn` output value into your GitHub repo settings as a secret (or hardcode it in your workflow files — it's not sensitive).

**State migration:**
Once the S3 bucket exists, add a backend block to `bootstrap/main.tf` pointing to `key = "bootstrap/terraform.tfstate"` and run `terraform init -migrate-state` to move the local state file into S3.

---

## Remote State

Each environment has its own isolated state file in S3:

```hcl
terraform {
  backend "s3" {
    bucket  = "your-project-tfstate"
    key     = "dev/terraform.tfstate"   # or "prod/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
  }
}
```

---

## EC2 Key Pair

The EC2 instance requires an existing key pair for SSH access. This is created manually — Terraform only references it by name.

**Steps:**
1. Go to AWS Console → EC2 → **Key Pairs** → Create key pair
2. Choose a name (e.g. `ec2-key-prod`), type RSA, format `.pem`
3. Download the `.pem` file and store it securely (it cannot be re-downloaded)
4. Set the name in `terraform.tfvars` for the target environment:
   ```hcl
   key_name = "ec2-key-prod"
   ```

> The private key is never stored in Terraform state or AWS. Keep the `.pem` file safe — it is also used as the `INSTANCE_KEY` GitHub Actions secret for SSH deploys.

---

## GitHub Actions Authentication (OIDC)

No AWS access keys are stored in GitHub. Instead, GitHub Actions assumes an IAM role directly using OIDC. The trust policy scopes access to your specific repository.

Every workflow that needs AWS access includes:

```yaml
permissions:
  id-token: write
  contents: read

steps:
  - name: Configure AWS credentials
    uses: aws-actions/configure-aws-credentials@v4
    with:
      role-to-assume: arn:aws:iam::YOUR_ACCOUNT_ID:role/github-actions-role
      aws-region: us-east-1
```

---

## First-Time Setup Order

On a fresh environment, the order matters:

1. Run bootstrap manually
2. Add the IAM role ARN to GitHub
3. Create EC2 key pair in AWS Console, set `key_name` in `terraform.tfvars` (see [EC2 Key Pair](#ec2-key-pair))
4. Trigger the infra pipeline (creates ECR, EC2, etc.)
5. Trigger the app pipeline (builds and deploys the Docker image)

The app pipeline will fail if run before the infra pipeline, since ECR won't exist yet.

## GitHub Actions Secrets Required

| Secret | Used by |
|---|---|
| `INSTANCE_KEY` | SSH private key for EC2 deploy |
| `INSTANCE_IP` | Public IP of the EC2 instance (prod) |
| `INSTANCE_IP_DEV` | Public IP of the EC2 instance (dev) |
| `AWS_INFRA_ROLE_ARN` | IAM role ARN for the infra pipeline (created by bootstrap) |
| `AWS_DEPLOY_ROLE_ARN` | IAM role ARN for the deploy pipeline (created by bootstrap) |
| `TF_STATE_BUCKET` | Name of the S3 bucket used for Terraform remote state |
