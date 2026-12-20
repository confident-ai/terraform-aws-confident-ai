output "database_url" {
  description = "PostgreSQL connection string (Helm secrets.data.DATABASE_URL)."
  value       = "postgresql://${aws_db_instance.this.username}:${urlencode(local.postgres_password)}@${aws_db_instance.this.address}:5432/${aws_db_instance.this.db_name}"
  sensitive   = true
}

output "region" {
  description = "AWS region (Helm storage.aws.region)."
  value       = data.aws_region.current.region
}

output "test_cases_bucket" {
  value = aws_s3_bucket.this["test_cases"].bucket
}

output "payloads_bucket" {
  value = aws_s3_bucket.this["payloads"].bucket
}

output "exports_bucket" {
  description = "Exports bucket (Helm storage.exportsBucket)."
  value       = aws_s3_bucket.this["exports"].bucket
}

output "ingestion_bucket" {
  description = "Ingestion bucket (Helm storage.ingestionBucket)."
  value       = aws_s3_bucket.this["ingestion"].bucket
}

output "clickhouse_backup_bucket" {
  value = try(aws_s3_bucket.this["clickhouse_backup"].bucket, null)
}

output "app_role_arn" {
  description = "IAM role the app assumes via Pod Identity (informational; no SA annotation needed)."
  value       = aws_iam_role.app.arn
}

output "redis_url" {
  description = "Managed Redis URL (Helm redis.externalUrl; set redis.internal=false). Null unless enabled."
  value       = try("redis://${aws_elasticache_replication_group.redis[0].primary_endpoint_address}:6379", null)
}

output "secrets_manager_secret_name" {
  description = "Empty Secrets Manager secret for ESO (Helm externalSecrets.remoteKey). Null unless created."
  value       = try(aws_secretsmanager_secret.app[0].name, null)
}

output "helm_values" {
  description = "Ready-to-paste Helm values. Pod Identity needs NO serviceAccount annotation."
  value       = <<-EOT
    serviceAccount:
      create: true
      name: ${var.confident_service_account_name}
    config:
      cloudProvider: AWS
    storage:
      testCasesBucket: ${aws_s3_bucket.this["test_cases"].bucket}
      payloadsBucket: ${aws_s3_bucket.this["payloads"].bucket}
      aws:
        region: ${data.aws_region.current.region}
  EOT
}
