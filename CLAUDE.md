# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a DevOps project that automates infrastructure provisioning and application deployment to AWS using Terraform and GitHub Actions. A static website runs in a Docker (Nginx) container on an EC2 instance, with the image stored in ECR.

## Architecture

Two independent pipelines:

```
Bootstrap (manual, once) → Infra Pipeline → App Pipeline
```

| Layer | Manages | Trigger |
|---|---|---|
| Bootstrap | S3 bucket for remote state, OIDC provider, IAM role | Manual (`terraform apply` locally) |
| Infra pipeline | ECR repo, EC2 instance, IAM role for EC2, security groups | Manual via `workflow_dispatch` |
| App pipeline | Docker build → ECR push → SSH deploy to EC2 | Auto on push to `main` |

### Key design decisions
- GitHub Actions authenticates to AWS via **OIDC** (no long-lived credentials stored in GitHub secrets)
- EC2 instance gets an IAM instance profile with `AmazonEC2ContainerRegistryReadOnly` so it can pull images
- Remote Terraform state lives in an S3 bucket (configured via `backend.hcl`, gitignored), with S3-native locking (`use_lockfile = true`)
- `infra/user_data.sh` bootstraps Docker on the EC2 instance at launch time
- All environment-specific values (bucket names, instance names, key pairs, ECR repo names) are supplied via `terraform.tfvars` (gitignored) — copy the `.example` files to get started

### Deployment flow (app pipeline)
1. Build Docker image from `app/` (Nginx serving `app/website/`)
2. Tag and push to ECR
3. SSH into EC2 using `INSTANCE_KEY` / `INSTANCE_IP` secrets, pull image, stop/remove old container, run new one on port 80

## Terraform

All Terraform files live in `infra/`. Environments are in `infra/environments/prod` and `infra/environments/dev`. Shared modules live in `infra/modules/`.

Backend config uses partial configuration — copy `backend.hcl.example` → `backend.hcl` in each directory and fill in your S3 bucket name before running `terraform init`.

```bash
cd infra/environments/prod   # or dev, or bootstrap
cp backend.hcl.example backend.hcl
cp terraform.tfvars.example terraform.tfvars
# edit both files with your values
terraform init -backend-config=backend.hcl
terraform validate
terraform plan
terraform apply
```

The GitHub Actions workflow is `workflow_dispatch`-only with three boolean inputs: `apply`, `plan_destroy`, `destroy`. It always runs `plan`; apply/destroy only run when the corresponding input is `true`.

## GitHub Actions Secrets Required

| Secret | Used by |
|---|---|
| `INSTANCE_KEY` | SSH private key for EC2 deploy |
| `INSTANCE_IP` | Public IP of the EC2 instance (prod) |
| `INSTANCE_IP_DEV` | Public IP of the EC2 instance (dev) |
| `AWS_INFRA_ROLE_ARN` | IAM role ARN for the infra pipeline (created by bootstrap) |
| `AWS_DEPLOY_ROLE_ARN` | IAM role ARN for the deploy pipeline (created by bootstrap) |
| `TF_STATE_BUCKET` | Name of the S3 bucket used for Terraform remote state |
