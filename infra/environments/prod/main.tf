terraform {
  backend "s3" {
    bucket  = "s3-bucket-name-placeholder" # Replace with the bucket name output by the bootstrap module
    key     = "prod/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
    use_lockfile = true
  }
}

locals {
  region      = "us-east-1"
  environment = "prod"
  tags = {
    Project    = var.tag_project
    Deployment = "terraform"
  }
}

provider "aws" {
  region = local.region
}

data "aws_vpc" "default" {
  default = true
}

module "ec2" {
  source        = "../../modules/ec2"
  ami           = var.ami
  instance_type = var.instance_type
  instance_name = var.instance_name
  key_name      = var.key_name
  vpc_id        = data.aws_vpc.default.id
  environment   = local.environment
  tags          = local.tags
}

module "ecr" {
  source          = "../../modules/ecr"
  repository_name = var.ecr_repository_name
  tags            = local.tags
}
