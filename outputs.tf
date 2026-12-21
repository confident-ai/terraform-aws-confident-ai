output "cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS API server endpoint."
  value       = module.eks.cluster_endpoint
}

output "configure_kubectl" {
  description = "Command to point kubectl at the cluster."
  value       = "aws eks update-kubeconfig --name ${module.eks.cluster_name} --region ${module.storage.region}"
}

output "database_url" {
  description = "PostgreSQL connection string (Helm secrets.data.DATABASE_URL)."
  value       = module.storage.database_url
  sensitive   = true
}

output "region" {
  description = "AWS region the resources were created in (Helm storage.aws.region)."
  value       = module.storage.region
}

output "test_cases_bucket" {
  description = "Test cases bucket (Helm storage.testCasesBucket)."
  value       = module.storage.test_cases_bucket
}

output "payloads_bucket" {
  description = "Payloads bucket (Helm storage.payloadsBucket)."
  value       = module.storage.payloads_bucket
}

output "exports_bucket" {
  description = "Exports bucket (Helm storage.exportsBucket)."
  value       = module.storage.exports_bucket
}

output "ingestion_bucket" {
  description = "Ingestion bucket (Helm storage.ingestionBucket)."
  value       = module.storage.ingestion_bucket
}

output "clickhouse_backup_bucket" {
  description = "ClickHouse backup bucket (Helm clickhouse.backup.s3.bucket; null unless confident_clickhouse_backup_bucket_enabled=true)."
  value       = module.storage.clickhouse_backup_bucket
}

output "code_executor_function_name" {
  description = "Helm codeExecutor.aws.lambdaFunctionName (null when disabled)."
  value       = local.create_lambda ? module.lambda[0].function_name : null
}

output "secrets_manager_secret_name" {
  description = "Helm externalSecrets.remoteKey (null unless confident_create_secrets_manager=true)."
  value       = module.storage.secrets_manager_secret_name
}

output "redis_url" {
  description = "Managed Redis URL (Helm redis.externalUrl; null unless confident_managed_redis_enabled=true)."
  value       = module.storage.redis_url
}

output "app_role_arn" {
  description = "IAM role the app assumes through its EKS Pod Identity association."
  value       = module.storage.app_role_arn
}

output "helm_values" {
  description = "Helm values for everything this module provisions, as YAML: pass it to the chart with -f. Holds no secrets: supply DATABASE_URL from the sensitive database_url output through secrets.data or the Secrets Manager secret."
  value       = module.storage.helm_values
}
