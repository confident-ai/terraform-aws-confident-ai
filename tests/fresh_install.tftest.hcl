mock_provider "aws" {
  source = "./tests/mocks/aws"
}

mock_provider "random" {}
mock_provider "tls" {}
mock_provider "time" {}
mock_provider "null" {}
mock_provider "cloudinit" {}

variables {
  confident_vpc_id                         = "vpc-0123456789abcdef0"
  confident_private_subnet_ids             = ["subnet-0aaaaaaaaaaaaaaaa", "subnet-0bbbbbbbbbbbbbbbb"]
  confident_code_executor_lambda_image_uri = "123456789012.dkr.ecr.us-east-1.amazonaws.com/code-sandbox:2.0.0"
  confident_managed_redis_enabled          = true
  confident_create_secrets_manager         = true
}

run "plans_before_the_cluster_exists" {
  command = plan
}
