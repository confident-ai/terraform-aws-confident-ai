variable "confident_application_name" {
  description = "Application name used as the prefix of every resource name: <application>-<environment>-..."
  type        = string
  default     = "confidentai"
}

variable "confident_application_code" {
  description = "Short application code used in compact names (RDS identifier, node group)."
  type        = string
  default     = "cai"
}

variable "confident_environment" {
  description = "Environment name used in resource names, e.g. prod or stage."
  type        = string
  default     = "stage"
}

variable "confident_environment_code" {
  description = "One-letter environment code used in compact names, e.g. p or s."
  type        = string
  default     = "s"
}

variable "confident_region_prefix" {
  description = "Region prefix used in compact names (RDS identifier, node group)."
  type        = string
  default     = "deaw"
}

variable "confident_database_type" {
  description = "Database type code used in the RDS identifier."
  type        = string
  default     = "pos"
}

variable "confident_tags" {
  description = "Tags added to every resource that supports them."
  type        = map(string)
  default     = {}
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
  description = "EKS Kubernetes version."
  type        = string
  default     = "1.36"
}

variable "confident_public_eks" {
  description = "Expose the EKS API server on a public endpoint (private access is always on). Needed to run kubectl and helm from outside the VPC."
  type        = bool
  default     = false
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
  description = "Optional IAM principal ARN granted cluster-admin through an EKS access entry."
  type        = string
  default     = ""
}

variable "confident_node_instance_types" {
  description = "Instance types for the managed node group."
  type        = list(string)
  default     = ["m6i.2xlarge"]
}

variable "confident_node_ami_type" {
  description = "AMI type for the managed node group."
  type        = string
  default     = "AL2023_x86_64_STANDARD"
}

variable "confident_node_ami_release_version" {
  description = "Pinned EKS AMI release version for the managed node group."
  type        = string
  default     = "1.36.2-20260818"
}

variable "confident_cloudwatch_logs_retention_in_days" {
  description = "Retention of the EKS control plane log group, in days."
  type        = number
  default     = 30
}

variable "confident_node_disk_size" {
  description = "Root volume size of each node, in GiB."
  type        = number
  default     = 100
}

variable "confident_node_group_min_size" {
  description = "Minimum number of nodes."
  type        = number
  default     = 4
}

variable "confident_node_group_max_size" {
  description = "Maximum number of nodes."
  type        = number
  default     = 8
}

variable "confident_node_group_desired_size" {
  description = "Desired number of nodes."
  type        = number
  default     = 6
}

variable "confident_psql_security_group_name" {
  description = "Name segment of the PostgreSQL security group: <application>-<environment>-<value>-sg."
  type        = string
  default     = "confident"
}

variable "confident_psql_version" {
  description = "PostgreSQL engine version."
  type        = string
  default     = "17"
}

variable "confident_psql_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.large"
}

variable "confident_psql_db_name" {
  description = "Name of the application database."
  type        = string
  default     = "confident_db"
}

variable "confident_psql_username" {
  description = "PostgreSQL master username."
  type        = string
  default     = "confident"
}

variable "confident_psql_password" {
  description = "PostgreSQL password. Leave empty to auto-generate a random one."
  type        = string
  default     = ""
  sensitive   = true
}

variable "confident_rds_allocated_storage" {
  description = "Initial RDS storage, in GiB."
  type        = number
  default     = 20
}

variable "confident_rds_max_allocated_storage" {
  description = "Upper limit for RDS storage autoscaling, in GiB."
  type        = number
  default     = 100
}

variable "confident_rds_multi_az" {
  description = "Run RDS as a Multi-AZ deployment."
  type        = bool
  default     = true
}

variable "confident_rds_backup_retention_period" {
  description = "Days of automated RDS backups to keep."
  type        = number
  default     = 7
}

variable "confident_rds_deletion_protection" {
  description = "Block deletion of the RDS instance and take a final snapshot when it is destroyed. Set to false and apply before destroying the instance."
  type        = bool
  default     = true
}

variable "confident_test_cases_bucket" {
  description = "Name segment of the test cases bucket: <application>-<environment>-<value>-bucket."
  type        = string
  default     = "testcases"
}

variable "confident_payloads_bucket" {
  description = "Name segment of the payloads bucket: <application>-<environment>-<value>-bucket."
  type        = string
  default     = "payloads"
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
  description = "Create a bucket for the chart's nightly ClickHouse backups and grant the app identity access to it."
  type        = bool
  default     = false
}

variable "confident_clickhouse_backup_bucket_name" {
  description = "Name segment of the ClickHouse backup bucket: <application>-<environment>-<value>-bucket."
  type        = string
  default     = "chbackups"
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
  description = "Create the sandboxed code-executor Lambda used by code-based metrics."
  type        = bool
  default     = true
}

variable "confident_code_executor_lambda_image_uri" {
  description = "Container image URI for the code-executor Lambda. Required when confident_code_executor_enabled=true."
  type        = string
  default     = ""
}

variable "confident_code_executor_lambda_timeout" {
  description = "Code-executor Lambda timeout, in seconds."
  type        = number
  default     = 300
}

variable "confident_code_executor_lambda_memory_size" {
  description = "Code-executor Lambda memory, in MiB."
  type        = number
  default     = 512
}

variable "confident_create_secrets_manager" {
  description = "Create an EMPTY Secrets Manager secret + Pod Identity for ESO (no values written)."
  type        = bool
  default     = false
}

variable "confident_secrets_name" {
  description = "Name segment of the Secrets Manager secret: <application>-<environment>-<value>-secret."
  type        = string
  default     = "confident"
}

variable "confident_eso_service_account_name" {
  description = "ServiceAccount of the External Secrets Operator that gets read access to the secret through Pod Identity."
  type        = string
  default     = "external-secrets-sa"
}

variable "confident_managed_redis_enabled" {
  description = "Provision ElastiCache for Redis instead of the chart's in-cluster Redis."
  type        = bool
  default     = false
}

variable "confident_redis_node_type" {
  description = "ElastiCache node type."
  type        = string
  default     = "cache.t4g.small"
}

variable "confident_redis_engine_version" {
  description = "ElastiCache Redis engine version."
  type        = string
  default     = "7.1"
}

variable "confident_redis_num_cache_clusters" {
  description = "Number of Redis nodes; more than 1 adds replicas with automatic failover."
  type        = number
  default     = 1
}
