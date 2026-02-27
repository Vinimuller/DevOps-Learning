output "instance_public_ip" {
  description = "Public IP of the prod EC2 instance"
  value       = module.ec2.instance_public_ip
}

output "ecr_repository_url" {
  description = "Prod ECR repository URL"
  value       = module.ecr.repository_url
}
