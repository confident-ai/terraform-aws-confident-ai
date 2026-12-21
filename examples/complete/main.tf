provider "aws" {
  region = var.confident_region
}

module "confident_ai" {
  source = "../.."

  confident_vpc_id             = var.confident_vpc_id
  confident_private_subnet_ids = var.confident_private_subnet_ids

  confident_environment      = "prod"
  confident_environment_code = "p"
  confident_tags = {
    Project   = "confident-ai"
    ManagedBy = "terraform"
  }

  confident_public_eks              = true
  confident_public_access_cidrs     = var.confident_public_access_cidrs
  confident_eks_admin_arn           = var.confident_eks_admin_arn
  confident_eks_deletion_protection = true
  confident_node_instance_types     = ["m6i.2xlarge"]
  confident_node_group_min_size     = 4
  confident_node_group_desired_size = 6
  confident_node_group_max_size     = 8

  confident_psql_instance_class         = "db.r6g.large"
  confident_rds_multi_az                = true
  confident_rds_backup_retention_period = 14
  confident_rds_deletion_protection     = true
  confident_database_ingress_cidrs      = var.confident_database_ingress_cidrs

  confident_ingestion_bucket_expiration_days = 1
  confident_clickhouse_backup_bucket_enabled = true

  confident_code_executor_enabled          = true
  confident_code_executor_lambda_image_uri = var.confident_code_executor_lambda_image_uri

  confident_create_secrets_manager = true

  confident_managed_redis_enabled    = true
  confident_redis_node_type          = "cache.r7g.large"
  confident_redis_num_cache_clusters = 2
}
