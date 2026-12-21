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
