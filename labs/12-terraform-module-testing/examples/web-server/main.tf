# Example: the books API on a single hardened VM, bootstrapped by the cloud-init file from lab 13.
terraform {
  required_version = ">= 1.9"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }
}

provider "aws" {
  region = "eu-west-1"
  default_tags {
    tags = { Project = "devops-learning-labs" }
  }
}

variable "vpc_id" {
  description = "Existing VPC ID."
  type        = string
}

variable "subnet_id" {
  description = "Existing subnet ID."
  type        = string
}

module "web_server" {
  source = "../.."

  name               = "books-api"
  vpc_id             = var.vpc_id
  subnet_id          = var.subnet_id
  allowed_http_cidrs = ["10.0.0.0/8"]
  user_data          = file("${path.module}/../../../13-cloud-init-user-data/cloud-init.yaml")
}

output "connect" {
  description = "Open a shell on the instance."
  value       = module.web_server.ssm_session_command
}
