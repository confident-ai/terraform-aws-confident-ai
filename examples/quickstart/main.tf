provider "aws" {
  region = var.confident_region
}

module "confident_ai" {
  source = "../.."

  confident_vpc_id             = var.confident_vpc_id
  confident_private_subnet_ids = var.confident_private_subnet_ids

  confident_public_eks            = true
  confident_code_executor_enabled = false
}
