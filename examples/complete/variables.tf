variable "confident_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "confident_vpc_id" {
  description = "Existing VPC to deploy into."
  type        = string
}

variable "confident_private_subnet_ids" {
  description = "Two or more existing private subnets in different availability zones."
  type        = list(string)
}

variable "confident_public_access_cidrs" {
  description = "CIDR blocks allowed to reach the EKS public API endpoint, e.g. your office or VPN ranges."
  type        = list(string)
}

variable "confident_eks_admin_arn" {
  description = "IAM principal granted cluster-admin, e.g. arn:aws:iam::111111111111:role/platform-admin."
  type        = string
}

variable "confident_database_ingress_cidrs" {
  description = "Extra CIDR blocks allowed to reach PostgreSQL and Redis, e.g. a bastion subnet."
  type        = list(string)
  default     = []
}

variable "confident_code_executor_lambda_image_uri" {
  description = "Code-executor container image URI provided by Confident AI."
  type        = string
}
