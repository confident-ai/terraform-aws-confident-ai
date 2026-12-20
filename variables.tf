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

variable "confident_database_type" {
  type    = string
  default = "pos"
}

variable "confident_tags" {
  type    = map(string)
  default = {}
}

variable "confident_vpc_id" {
  description = "Existing VPC to deploy into."
  type        = string
}

variable "confident_private_subnet_ids" {
  description = "Existing private subnets for EKS and RDS (>= 2, different AZs)."
  type        = list(string)

  validation {
    condition     = length(var.confident_private_subnet_ids) >= 2
    error_message = "Provide at least two private subnets in different availability zones."
  }
}

variable "confident_database_ingress_cidrs" {
  description = "Extra CIDRs allowed to reach the DB (the cluster node SG is allowed automatically)."
  type        = list(string)
  default     = []
}

variable "confident_kubernetes_version" {
  type    = string
  default = "1.36"
}

variable "confident_public_eks" {
  type    = bool
  default = false
}

variable "confident_public_access_cidrs" {
  description = "CIDR blocks allowed to reach the EKS public API endpoint when confident_public_eks is true. Narrow it to your office or VPN ranges."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = length(var.confident_public_access_cidrs) > 0 && alltrue([for cidr in var.confident_public_access_cidrs : can(cidrhost(cidr, 0))])
    error_message = "confident_public_access_cidrs must list at least one valid IPv4 CIDR block, e.g. 203.0.113.0/24."
  }
}

variable "confident_eks_deletion_protection" {
  description = "Block deletion of the EKS cluster, which holds the in-cluster ClickHouse and Redis volumes. Set to false and apply before destroying the cluster."
  type        = bool
  default     = true
}

variable "confident_eks_admin_arn" {
  type    = string
  default = ""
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
  type    = string
  default = "1.36.2-20260818"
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
  default = 4
}

variable "confident_node_group_max_size" {
  type    = number
  default = 8
}

variable "confident_node_group_desired_size" {
  type    = number
  default = 6
}

variable "confident_psql_security_group_name" {
  type    = string
  default = "confident"
}

variable "confident_psql_version" {
  type    = string
  default = "17"
}

variable "confident_psql_instance_class" {
  type    = string
  default = "db.t4g.large"
}

variable "confident_psql_db_name" {
  type    = string
  default = "confident_db"
}

variable "confident_psql_username" {
  type    = string
  default = "confident"
}

variable "confident_psql_password" {
  description = "PostgreSQL password. Leave empty to auto-generate a random one."
  type        = string
  default     = ""
  sensitive   = true
}

variable "confident_rds_allocated_storage" {
  type    = number
  default = 20
}

variable "confident_rds_max_allocated_storage" {
  type    = number
  default = 100
}

variable "confident_rds_multi_az" {
  type    = bool
  default = true
}

variable "confident_rds_backup_retention_period" {
  type    = number
  default = 7
}

variable "confident_rds_deletion_protection" {
  description = "Block deletion of the RDS instance and take a final snapshot when it is destroyed. Set to false and apply before destroying the instance."
  type        = bool
  default     = true
}

variable "confident_test_cases_bucket" {
  type    = string
  default = "testcases"
}

variable "confident_payloads_bucket" {
  type    = string
  default = "payloads"
}

variable "confident_exports_bucket" {
  description = "Name segment of the exports bucket that holds generated CSV/JSONL exports: <application>-<environment>-<value>-bucket."
  type        = string
  default     = "exports"
}

variable "confident_ingestion_bucket" {
  description = "Name segment of the ingestion bucket that stages transient trace payloads between the API and the ingestion worker: <application>-<environment>-<value>-bucket."
  type        = string
  default     = "ingestion"
}

variable "confident_ingestion_bucket_expiration_days" {
  description = "Days after which objects left in the ingestion bucket expire. The ingestion worker deletes payloads once a trace is stored, so this only clears failed or superseded batches."
  type        = number
  default     = 1

  validation {
    condition     = var.confident_ingestion_bucket_expiration_days >= 1 && floor(var.confident_ingestion_bucket_expiration_days) == var.confident_ingestion_bucket_expiration_days
    error_message = "confident_ingestion_bucket_expiration_days must be a whole number of days, at least 1."
  }
}

variable "confident_clickhouse_backup_bucket_enabled" {
  type    = bool
  default = false
}

variable "confident_clickhouse_backup_bucket_name" {
  type    = string
  default = "chbackups"
}

variable "confident_service_account_namespace" {
  description = "Namespace of the app ServiceAccount the Pod Identity association targets (Helm release namespace)."
  type        = string
  default     = "confident-ai"
}

variable "confident_service_account_name" {
  description = "Name of the app ServiceAccount the Pod Identity association targets (Helm serviceAccount.name). Matches the chart's fullnameOverride=confident."
  type        = string
  default     = "confident"
}

variable "confident_code_executor_enabled" {
  type    = bool
  default = true
}

variable "confident_code_executor_lambda_image_uri" {
  description = "Container image URI for the code-executor Lambda. Required when confident_code_executor_enabled=true."
  type        = string
  default     = ""
}

variable "confident_code_executor_lambda_timeout" {
  type    = number
  default = 300
}

variable "confident_code_executor_lambda_memory_size" {
  type    = number
  default = 512
}

variable "confident_create_secrets_manager" {
  description = "Create an EMPTY Secrets Manager secret + Pod Identity for ESO (no values written)."
  type        = bool
  default     = false
}

variable "confident_secrets_name" {
  type    = string
  default = "confident"
}

variable "confident_eso_service_account_name" {
  type    = string
  default = "external-secrets-sa"
}

variable "confident_managed_redis_enabled" {
  type    = bool
  default = false
}

variable "confident_redis_node_type" {
  type    = string
  default = "cache.t4g.small"
}

variable "confident_redis_engine_version" {
  type    = string
  default = "7.1"
}

variable "confident_redis_num_cache_clusters" {
  type    = number
  default = 1
}
