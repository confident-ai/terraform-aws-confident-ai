output "configure_kubectl" {
  description = "Run this to point kubectl at the new cluster."
  value       = module.confident_ai.configure_kubectl
}

output "helm_values" {
  description = "Helm values for the confident-ai chart."
  value       = module.confident_ai.helm_values
}

output "database_url" {
  description = "PostgreSQL connection string for the chart's secrets.data.DATABASE_URL."
  value       = module.confident_ai.database_url
  sensitive   = true
}
