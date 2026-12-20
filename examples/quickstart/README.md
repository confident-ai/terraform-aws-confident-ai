# Quickstart

The smallest working install: your existing VPC and private subnets, the default `stage` naming, a public EKS endpoint so you can run `kubectl` and `helm` from your machine, and no code-executor Lambda. Every S3 bucket, RDS PostgreSQL and the app's Pod Identity role are created with their defaults.

## Run it

```bash
cat > terraform.tfvars <<'TFVARS'
confident_vpc_id             = "vpc-0abc1234def567890"
confident_private_subnet_ids = ["subnet-0aaa1111bbbb22223", "subnet-0ccc3333dddd44445"]
TFVARS

terraform init
terraform apply

eval "$(terraform output -raw configure_kubectl)"
terraform output -raw helm_values > values.terraform.yaml
```

Then install the chart with `values.terraform.yaml` plus your own values file, passing the database URL as a secret:

```bash
helm install confident-ai oci://<chart registry>/confident-ai -n confident-ai --create-namespace \
  -f values.terraform.yaml -f values.yaml \
  --set-string secrets.data.DATABASE_URL="$(terraform output -raw database_url)"
```

This example uses `source = "../.."` so it always tracks this repository. In your own configuration use the registry source:

```hcl
module "confident_ai" {
  source  = "confident-ai/confident-ai/aws"
  version = "~> 0.2"

  confident_vpc_id             = "vpc-0abc1234def567890"
  confident_private_subnet_ids = ["subnet-0aaa1111bbbb22223", "subnet-0ccc3333dddd44445"]

  confident_public_eks            = true
  confident_code_executor_enabled = false
}
```

RDS and the EKS cluster are protected from deletion. To tear the example down, set `confident_rds_deletion_protection = false` and `confident_eks_deletion_protection = false` in the module block, run `terraform apply`, then `terraform destroy`.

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
| confident\_private\_subnet\_ids | Two or more existing private subnets in different availability zones. | `list(string)` | n/a | yes |
| confident\_vpc\_id | Existing VPC to deploy into. | `string` | n/a | yes |
| confident\_region | AWS region to deploy into. | `string` | `"us-east-1"` | no |

### Outputs

| Name | Description |
| ---- | ----------- |
| configure\_kubectl | Run this to point kubectl at the new cluster. |
| database\_url | PostgreSQL connection string for the chart's secrets.data.DATABASE\_URL. |
| helm\_values | Helm values for the confident-ai chart. |
<!-- END_TF_DOCS -->
