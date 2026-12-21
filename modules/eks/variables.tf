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
  default = "1.36"
}

variable "confident_public_eks" {
  description = "Expose the API server publicly (private access is always on)."
  type        = bool
  default     = false
}

variable "confident_public_access_cidrs" {
  description = "CIDR blocks allowed to reach the public API server endpoint when confident_public_eks is true."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = length(var.confident_public_access_cidrs) > 0 && alltrue([for cidr in var.confident_public_access_cidrs : can(cidrhost(cidr, 0))])
    error_message = "confident_public_access_cidrs must list at least one valid IPv4 CIDR block, e.g. 203.0.113.0/24."
  }
}

variable "confident_eks_deletion_protection" {
  description = "Block deletion of the EKS cluster until this is turned off."
  type        = bool
  default     = true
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
  default     = "1.36.2-20260818"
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
