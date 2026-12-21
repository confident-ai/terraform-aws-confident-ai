# --- Naming ---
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

# --- Networking (existing VPC) ---
variable "confident_vpc_id" {
  type = string
}

variable "confident_database_subnet_ids" {
  description = "Existing private subnets for the RDS subnet group (>= 2, different AZs)."
  type        = list(string)

  validation {
    condition     = length(var.confident_database_subnet_ids) >= 2
    error_message = "Provide at least two subnets in different availability zones."
  }
}

variable "confident_database_ingress_cidrs" {
  type    = list(string)
  default = []
}

variable "confident_database_ingress_security_group_ids" {
  type    = list(string)
  default = []
}

variable "confident_database_ingress_security_groups" {
  description = "Security groups allowed to reach PostgreSQL and Redis, keyed by a fixed label. Unlike confident_database_ingress_security_group_ids, the IDs may be unknown until apply."
  type        = map(string)
  default     = {}
}

# --- PostgreSQL (RDS) ---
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
  description = "Block deletion of the RDS instance and take a final snapshot on destroy."
  type        = bool
  default     = true
}

# --- Object storage (S3) ---
variable "confident_test_cases_bucket" {
  type    = string
  default = "testcases"
}

variable "confident_payloads_bucket" {
  type    = string
  default = "payloads"
}

variable "confident_exports_bucket" {
  description = "Name segment of the exports bucket (generated CSV/JSONL exports)."
  type        = string
  default     = "exports"
}

variable "confident_ingestion_bucket" {
  description = "Name segment of the ingestion bucket (transient trace payloads)."
  type        = string
  default     = "ingestion"
}

variable "confident_ingestion_bucket_expiration_days" {
  description = "Days after which leftover objects in the ingestion bucket expire."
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

# --- App identity (EKS Pod Identity — NOT IRSA/OIDC) ---
variable "confident_cluster_name" {
  description = "EKS cluster name to create the Pod Identity associations against."
  type        = string
}

variable "confident_service_account_namespace" {
  type    = string
  default = "confident-ai"
}

variable "confident_service_account_name" {
  type    = string
  default = "confident"
}

variable "confident_code_executor_function_arn" {
  description = "If set, grants the app lambda:InvokeFunction on this code-executor Lambda."
  type        = string
  default     = ""
}

# --- Optional secret store for the External Secrets Operator ---
variable "confident_create_secrets_manager" {
  description = "Create an EMPTY Secrets Manager secret + a Pod Identity association so ESO can read it. No values are written."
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

# --- Optional managed Redis (ElastiCache) — alternative to the chart's bundled Redis ---
variable "confident_managed_redis_enabled" {
  description = "Provision ElastiCache for Redis and output redis_url (set the chart's redis.internal=false, redis.externalUrl)."
  type        = bool
  default     = false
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
  description = "Number of nodes; > 1 enables automatic failover (replicas)."
  type        = number
  default     = 1
}

variable "confident_psql_password" {
  description = "PostgreSQL password. Empty generates a random one."
  type        = string
  default     = ""
  sensitive   = true
}
