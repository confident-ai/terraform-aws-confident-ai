mock_provider "aws" {
  source          = "./tests/mocks/aws"
  override_during = plan
}

mock_provider "random" {}
mock_provider "tls" {}
mock_provider "time" {}
mock_provider "null" {}
mock_provider "cloudinit" {}

variables {
  confident_vpc_id                = "vpc-0123456789abcdef0"
  confident_private_subnet_ids    = ["subnet-0aaaaaaaaaaaaaaaa", "subnet-0bbbbbbbbbbbbbbbb"]
  confident_code_executor_enabled = false
}

run "public_endpoint_accepts_cidrs" {
  command = plan

  variables {
    confident_public_eks          = true
    confident_public_access_cidrs = ["203.0.113.0/24", "198.51.100.7/32"]
  }
}

run "public_access_cidrs_reject_invalid_blocks" {
  command = plan

  variables {
    confident_public_eks          = true
    confident_public_access_cidrs = ["not-a-cidr"]
  }

  expect_failures = [var.confident_public_access_cidrs]
}

run "public_access_cidrs_reject_an_empty_list" {
  command = plan

  variables {
    confident_public_access_cidrs = []
  }

  expect_failures = [var.confident_public_access_cidrs]
}

run "eks_module_validates_cidrs_too" {
  command = plan

  module {
    source = "./modules/eks"
  }

  variables {
    confident_public_access_cidrs = ["10.0.0.0/33"]
  }

  expect_failures = [var.confident_public_access_cidrs]
}
