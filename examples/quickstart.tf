terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "confident_ai" {
  source  = "confident-ai/confident-ai/aws"
  version = "~> 0.1"

  confident_vpc_id             = "vpc-xxxxxxxx"
  confident_private_subnet_ids = ["subnet-aaaa", "subnet-bbbb"]

  confident_environment      = "prod"
  confident_environment_code = "p"

  confident_public_eks            = true
  confident_code_executor_enabled = false
}

output "configure_kubectl" {
  description = "Run this to point kubectl at the new cluster."
  value       = module.confident_ai.configure_kubectl
}

output "database_url" {
  description = "-> Helm secrets.data.DATABASE_URL"
  value       = module.confident_ai.database_url
  sensitive   = true
}

output "test_cases_bucket" {
  value = module.confident_ai.test_cases_bucket
}

output "payloads_bucket" {
  value = module.confident_ai.payloads_bucket
}
