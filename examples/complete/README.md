# Complete

Every feature of the module turned on, sized for production:

- `prod` naming and tags on every resource.
- A public EKS endpoint limited to `confident_public_access_cidrs`, an extra cluster admin, and deletion protection.
- Multi-AZ RDS PostgreSQL with 14 days of backups, deletion protection and a final snapshot.
- All five S3 buckets: test cases, payloads, exports, ingestion (objects expire after a day) and ClickHouse backups.
- The sandboxed code-executor Lambda.
- An empty Secrets Manager secret that the External Secrets Operator reads through Pod Identity.
- A two-node ElastiCache for Redis replication group with automatic failover and `maxmemory-policy noeviction`.

## Run it

```bash
cat > terraform.tfvars <<'TFVARS'
confident_vpc_id                         = "vpc-0abc1234def567890"
confident_private_subnet_ids             = ["subnet-0aaa1111bbbb22223", "subnet-0ccc3333dddd44445"]
confident_public_access_cidrs            = ["203.0.113.0/24"]
confident_eks_admin_arn                  = "arn:aws:iam::111111111111:role/platform-admin"
confident_code_executor_lambda_image_uri = "<image URI provided by Confident AI>"
TFVARS

terraform init
terraform apply
```

`helm_values` switches the chart to External Secrets, so the app Secret comes from the Secrets Manager secret. Write the secret's JSON before installing the chart. Every property becomes a key of the app Secret, so add the chart's other `secrets.data` keys (license key, model provider keys, email credentials) the same way:

```bash
aws secretsmanager put-secret-value \
  --secret-id "$(terraform output -raw secrets_manager_secret_name)" \
  --secret-string "$(jq -n \
    --arg db "$(terraform output -raw database_url)" \
    --arg auth "$(openssl rand -hex 32)" \
    '{DATABASE_URL: $db, BETTER_AUTH_SECRET: $auth}')"

eval "$(terraform output -raw configure_kubectl)"
terraform output -raw helm_values > values.terraform.yaml
helm install confident-ai oci://<chart registry>/confident-ai -n confident-ai --create-namespace \
  -f values.terraform.yaml -f values.yaml
```

The External Secrets Operator must already run in the cluster as the `external-secrets-sa` ServiceAccount in the release namespace, which is what the module's Pod Identity association targets.

<!-- BEGIN_TF_DOCS -->
### Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.5 |
| aws | >= 6.59 |
| random | >= 3.5 |

### Providers

No providers.

### Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| confident\_ai | ../.. | n/a |

### Resources

No resources.

### Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| confident\_code\_executor\_lambda\_image\_uri | Code-executor container image URI provided by Confident AI. | `string` | n/a | yes |
| confident\_eks\_admin\_arn | IAM principal granted cluster-admin, e.g. arn:aws:iam::111111111111:role/platform-admin. | `string` | n/a | yes |
| confident\_private\_subnet\_ids | Two or more existing private subnets in different availability zones. | `list(string)` | n/a | yes |
| confident\_public\_access\_cidrs | CIDR blocks allowed to reach the EKS public API endpoint, e.g. your office or VPN ranges. | `list(string)` | n/a | yes |
| confident\_vpc\_id | Existing VPC to deploy into. | `string` | n/a | yes |
| confident\_database\_ingress\_cidrs | Extra CIDR blocks allowed to reach PostgreSQL and Redis, e.g. a bastion subnet. | `list(string)` | `[]` | no |
| confident\_region | AWS region to deploy into. | `string` | `"us-east-1"` | no |

### Outputs

| Name | Description |
| ---- | ----------- |
| app\_role\_arn | IAM role the app assumes through EKS Pod Identity. |
| buckets | Every S3 bucket the module created. |
| configure\_kubectl | Run this to point kubectl at the new cluster. |
| database\_url | PostgreSQL connection string. Store it as DATABASE\_URL in the Secrets Manager secret. |
| helm\_values | Helm values for the confident-ai chart. |
| secrets\_manager\_secret\_name | Secrets Manager secret the External Secrets Operator reads the app Secret from. |
<!-- END_TF_DOCS -->
