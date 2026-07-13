variable "confident_application_name" {
  type    = string
  default = "confidentai"
}

variable "confident_application_code" {
  type    = string
  default = "cai"
}

variable "confident_environment" {
  type    = string
  default = "stage"
}

variable "confident_environment_code" {
  type    = string
  default = "s"
}

variable "confident_region_prefix" {
  type    = string
  default = "deaw"
}

variable "confident_tags" {
  type    = map(string)
  default = {}
}

# --- Networking (existing VPC/subnets) ---
variable "confident_vpc_id" {
  type = string
}

variable "confident_private_subnet_ids" {
  description = "Private subnets for the control plane and worker nodes."
  type        = list(string)
}

# --- Cluster ---
variable "confident_kubernetes_version" {
  type    = string
  default = "1.34"
}

variable "confident_public_eks" {
  description = "Expose the API server publicly (private access is always on)."
  type        = bool
  default     = false
}

variable "confident_eks_admin_arn" {
  description = "Optional IAM principal granted cluster-admin via an access entry."
  type        = string
  default     = ""
}

variable "confident_node_instance_types" {
  type    = list(string)
  default = ["m6i.2xlarge"]
}

variable "confident_node_ami_type" {
  type    = string
  default = "AL2023_x86_64_STANDARD"
}

variable "confident_node_ami_release_version" {
  description = "Pinned EKS AMI release version (matches the battle-tested config)."
  type        = string
  default     = "1.34.4-20260224"
}

variable "confident_cloudwatch_logs_retention_in_days" {
  type    = number
  default = 30
}

variable "confident_node_disk_size" {
  type    = number
  default = 100
}

variable "confident_node_group_min_size" {
  type    = number
  default = 2
}

variable "confident_node_group_max_size" {
  type    = number
  default = 8
}

variable "confident_node_group_desired_size" {
  type    = number
  default = 4
}
