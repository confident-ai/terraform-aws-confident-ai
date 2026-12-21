locals {
  create_lambda = var.confident_code_executor_enabled
}


module "eks" {
  source = "./modules/eks"

  confident_application_name = var.confident_application_name
  confident_application_code = var.confident_application_code
  confident_environment      = var.confident_environment
  confident_environment_code = var.confident_environment_code
  confident_region_prefix    = var.confident_region_prefix
  confident_tags             = var.confident_tags

  confident_vpc_id             = var.confident_vpc_id
  confident_private_subnet_ids = var.confident_private_subnet_ids

  confident_kubernetes_version                = var.confident_kubernetes_version
  confident_public_eks                        = var.confident_public_eks
  confident_public_access_cidrs               = var.confident_public_access_cidrs
  confident_eks_deletion_protection           = var.confident_eks_deletion_protection
  confident_eks_admin_arn                     = var.confident_eks_admin_arn
  confident_node_instance_types               = var.confident_node_instance_types
  confident_node_ami_type                     = var.confident_node_ami_type
  confident_node_ami_release_version          = var.confident_node_ami_release_version
  confident_node_disk_size                    = var.confident_node_disk_size
  confident_node_group_min_size               = var.confident_node_group_min_size
  confident_node_group_max_size               = var.confident_node_group_max_size
  confident_node_group_desired_size           = var.confident_node_group_desired_size
  confident_cloudwatch_logs_retention_in_days = var.confident_cloudwatch_logs_retention_in_days
}

module "lambda" {
  source = "./modules/lambda"
  count  = local.create_lambda ? 1 : 0

  confident_application_name = var.confident_application_name
  confident_environment      = var.confident_environment
  confident_tags             = var.confident_tags

  confident_code_executor_lambda_image_uri   = var.confident_code_executor_lambda_image_uri
  confident_code_executor_lambda_timeout     = var.confident_code_executor_lambda_timeout
  confident_code_executor_lambda_memory_size = var.confident_code_executor_lambda_memory_size
}

module "storage" {
  source = "./modules/storage"

  confident_application_name = var.confident_application_name
  confident_application_code = var.confident_application_code
  confident_environment      = var.confident_environment
  confident_environment_code = var.confident_environment_code
  confident_region_prefix    = var.confident_region_prefix
  confident_database_type    = var.confident_database_type
  confident_tags             = var.confident_tags

  confident_vpc_id                           = var.confident_vpc_id
  confident_database_subnet_ids              = var.confident_private_subnet_ids
  confident_database_ingress_security_groups = { eks_nodes = module.eks.node_security_group_id }
  confident_database_ingress_cidrs           = var.confident_database_ingress_cidrs

  confident_psql_security_group_name    = var.confident_psql_security_group_name
  confident_psql_version                = var.confident_psql_version
  confident_psql_instance_class         = var.confident_psql_instance_class
  confident_psql_db_name                = var.confident_psql_db_name
  confident_psql_username               = var.confident_psql_username
  confident_psql_password               = var.confident_psql_password
  confident_rds_allocated_storage       = var.confident_rds_allocated_storage
  confident_rds_max_allocated_storage   = var.confident_rds_max_allocated_storage
  confident_rds_multi_az                = var.confident_rds_multi_az
  confident_rds_backup_retention_period = var.confident_rds_backup_retention_period
  confident_rds_deletion_protection     = var.confident_rds_deletion_protection

  confident_test_cases_bucket                = var.confident_test_cases_bucket
  confident_payloads_bucket                  = var.confident_payloads_bucket
  confident_exports_bucket                   = var.confident_exports_bucket
  confident_ingestion_bucket                 = var.confident_ingestion_bucket
  confident_ingestion_bucket_expiration_days = var.confident_ingestion_bucket_expiration_days
  confident_clickhouse_backup_bucket_enabled = var.confident_clickhouse_backup_bucket_enabled
  confident_clickhouse_backup_bucket_name    = var.confident_clickhouse_backup_bucket_name

  confident_cluster_name              = module.eks.cluster_name
  confident_service_account_namespace = var.confident_service_account_namespace
  confident_service_account_name      = var.confident_service_account_name

  confident_code_executor_function_arn = local.create_lambda ? module.lambda[0].function_arn : ""

  confident_create_secrets_manager   = var.confident_create_secrets_manager
  confident_secrets_name             = var.confident_secrets_name
  confident_eso_service_account_name = var.confident_eso_service_account_name

  confident_managed_redis_enabled    = var.confident_managed_redis_enabled
  confident_redis_node_type          = var.confident_redis_node_type
  confident_redis_engine_version     = var.confident_redis_engine_version
  confident_redis_num_cache_clusters = var.confident_redis_num_cache_clusters
}
