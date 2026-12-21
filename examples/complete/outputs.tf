output "configure_kubectl" {
  description = "Run this to point kubectl at the new cluster."
  value       = module.confident_ai.configure_kubectl
}

output "helm_values" {
  description = "Helm values for the confident-ai chart."
  value       = module.confident_ai.helm_values
}

output "database_url" {
  description = "PostgreSQL connection string. Store it as DATABASE_URL in the Secrets Manager secret."
  value       = module.confident_ai.database_url
  sensitive   = true
}

output "secrets_manager_secret_name" {
  description = "Secrets Manager secret the External Secrets Operator reads the app Secret from."
  value       = module.confident_ai.secrets_manager_secret_name
}

output "app_role_arn" {
  description = "IAM role the app assumes through EKS Pod Identity."
  value       = module.confident_ai.app_role_arn
}

output "buckets" {
  description = "Every S3 bucket the module created."
  value = {
    test_cases        = module.confident_ai.test_cases_bucket
    payloads          = module.confident_ai.payloads_bucket
    exports           = module.confident_ai.exports_bucket
    ingestion         = module.confident_ai.ingestion_bucket
    clickhouse_backup = module.confident_ai.clickhouse_backup_bucket
  }
}
