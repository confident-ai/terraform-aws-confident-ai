# Confident AI on AWS: Terraform

Terraform module that stands up the cloud infrastructure for a self-hosted [Confident AI](https://confident-ai.com) deployment on AWS, ready for the `confident-ai` Helm chart. It creates an EKS cluster, an RDS PostgreSQL database, S3 buckets, and the IAM plumbing the app needs, using **EKS Pod Identity**, so there are no static credentials anywhere.

> Registry: `confident-ai/confident-ai/aws` · deploys into an **existing VPC** (it never creates one).

## Architecture

![Confident AI on AWS](https://raw.githubusercontent.com/confident-ai/terraform-aws-confident-ai/main/public/architecture.png)

Into a VPC and private subnets you already have, this module provisions:

- **Amazon EKS**: cluster, managed node group, and the EBS CSI + Pod Identity add-ons.
- **Amazon RDS for PostgreSQL**: private, in your subnets; the app's primary database.
- **Amazon S3**: two buckets (test cases + payloads) for object storage.
- **App identity**: an IAM role bound to the app's Kubernetes ServiceAccount through an **EKS Pod Identity association** (no access keys, no OIDC/IRSA).
- **Code executor** _(optional, on by default)_: a sandboxed Lambda for code-based metrics.
- **Secrets Manager** _(optional)_: an empty secret + Pod Identity for the External Secrets Operator.
- **ElastiCache for Redis** _(optional)_: managed Redis instead of the in-cluster one.

ClickHouse and Redis run inside the cluster by default (the Helm chart installs them). Cluster add-ons like an ingress controller, cert-manager, or the External Secrets Operator are environment choices and are **not** installed here, the module builds infrastructure only; the Helm chart deploys the application.

## Prerequisites

- `terraform` ≥ 1.5, the `aws` CLI, `kubectl`, and `helm` ≥ 3.8.
- AWS credentials (`aws configure` / SSO) allowed to create EKS, RDS, S3, and IAM.
- An **existing VPC** with **two private subnets in different AZs** (with outbound internet via a NAT gateway, so nodes can pull images). Need to create one? See [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/aws).

## Usage

```hcl
provider "aws" {
  region = "us-east-1"
}

module "confident_ai" {
  source  = "confident-ai/confident-ai/aws"
  version = "~> 0.1"

  # your existing network
  confident_vpc_id             = "vpc-0abc123..."
  confident_private_subnet_ids = ["subnet-0a...", "subnet-0b..."]

  # prod naming convention
  confident_environment      = "prod"
  confident_environment_code = "p"

  confident_public_eks = true   # reach the API from your machine (false = private-only)
}
```

```bash
terraform init
terraform apply
eval "$(terraform output -raw configure_kubectl)"   # point kubectl at the new cluster
```

The AWS region comes from the provider (there is no region variable). For a complete minimal config see [`examples/quickstart.tf`](./examples/quickstart.tf); for an end-to-end walkthrough that also creates the network and installs the chart, see [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/aws).

## Deploying the application

This module is infrastructure only. Install the app with the `confident-ai` Helm chart, wiring these outputs into its values:

| Terraform output                        | Helm value                                           |
| --------------------------------------- | ---------------------------------------------------- |
| `database_url` (sensitive)              | `secrets.data.DATABASE_URL`                          |
| `test_cases_bucket` / `payloads_bucket` | `storage.testCasesBucket` / `storage.payloadsBucket` |
| `region`                                | `storage.aws.region`                                 |
| `code_executor_function_name`           | `codeExecutor.aws.lambdaFunctionName`                |
| `secrets_manager_secret_name`           | `secrets.externalSecrets.remoteKey`                  |
| `redis_url`                             | `redis.externalUrl`                                  |

Because the app uses EKS Pod Identity, its ServiceAccount needs **no** annotation. `terraform output helm_values` prints a ready-to-paste values snippet. Full walkthrough (secrets, ingress, managed Redis, code executor): [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/aws).

## Inputs

**Required**

| Name                           | Description                                              |
| ------------------------------ | -------------------------------------------------------- |
| `confident_vpc_id`             | Existing VPC to deploy into.                             |
| `confident_private_subnet_ids` | ≥ 2 existing private subnets, different AZs (EKS + RDS). |

**Commonly set** (all optional, with sensible prod defaults)

| Name                                                                           | Default                 | Description                                                                   |
| ------------------------------------------------------------------------------ | ----------------------- | ----------------------------------------------------------------------------- |
| `confident_environment` / `confident_environment_code`                         | `stage` / `s`           | Environment name used in resource naming (use `prod` / `p`).                  |
| `confident_public_eks`                                                         | `false`                 | Expose the EKS public endpoint (needed to run kubectl/helm from your laptop). |
| `confident_eks_admin_arn`                                                      | `""`                    | Extra IAM principal granted cluster-admin.                                    |
| `confident_node_instance_types` / `confident_node_group_desired_size`          | `["m6i.2xlarge"]` / `4` | Node group sizing.                                                            |
| `confident_code_executor_enabled` / `confident_code_executor_lambda_image_uri` | `true` / `""`           | Code-executor Lambda (image URI required when enabled).                       |
| `confident_create_secrets_manager`                                             | `false`                 | Empty Secrets Manager secret + ESO Pod Identity.                              |
| `confident_managed_redis_enabled`                                              | `false`                 | Provision ElastiCache instead of in-cluster Redis.                            |
| `confident_rds_deletion_protection` / `confident_rds_multi_az`                 | `false` / `true`        | RDS durability options.                                                       |

See [`variables.tf`](./variables.tf) for the complete list (naming, RDS sizing, backups, tags, …).

## Outputs

| Name                                                                 | Description                                                |
| -------------------------------------------------------------------- | ---------------------------------------------------------- |
| `configure_kubectl`                                                  | `aws eks update-kubeconfig …` command for the new cluster. |
| `cluster_name` / `cluster_endpoint`                                  | EKS cluster identifiers.                                   |
| `database_url` _(sensitive)_                                         | PostgreSQL connection string for the Helm chart.           |
| `region`                                                             | Region the resources were created in.                      |
| `test_cases_bucket` / `payloads_bucket` / `clickhouse_backup_bucket` | S3 bucket names.                                           |
| `code_executor_function_name`                                        | Lambda name (null when disabled).                          |
| `secrets_manager_secret_name`                                        | Secret name for ESO (null unless enabled).                 |
| `redis_url`                                                          | Managed Redis URL (null unless enabled).                   |
| `helm_values`                                                        | Ready-to-paste Helm values snippet.                        |

## Notes

- **EKS Pod Identity, never OIDC/IRSA**: the app and ESO get IAM via `aws_eks_pod_identity_association`; the Helm ServiceAccount carries no annotation.
- **Composed root**: the cluster name flows into the storage layer's Pod Identity associations, so Terraform sequences cluster creation first. You can also consume a single layer directly, e.g. `source = ".../aws//modules/storage"`.
- **Code executor** is created by default; set `confident_code_executor_enabled = false` to skip it, otherwise `confident_code_executor_lambda_image_uri` (provided by Confident AI) is required.
- **Secrets Manager**, when enabled, creates an _empty_ secret named `<app>-<env>-<confident_secrets_name>-secret`, you populate it out-of-band.
- The database password is generated and exposed only through the sensitive `database_url` output.
