# Confident AI on AWS: Terraform

Terraform module that stands up the cloud infrastructure for a self-hosted [Confident AI](https://confident-ai.com) deployment on AWS, ready for the `confident-ai` Helm chart. It creates an EKS cluster, an RDS PostgreSQL database, S3 buckets, and the IAM plumbing the app needs, using **EKS Pod Identity**, so there are no static credentials anywhere.

> Registry: `confident-ai/confident-ai/aws` · deploys into an **existing VPC** (it never creates one).

## Architecture

![Confident AI on AWS](https://raw.githubusercontent.com/confident-ai/terraform-aws-confident-ai/main/public/architecture.png)

Into a VPC and private subnets you already have, this module provisions:

- **Amazon EKS**: cluster, managed node group, and the EBS CSI + Pod Identity add-ons. The public endpoint is optional and can be limited to your CIDR ranges.
- **Amazon RDS for PostgreSQL**: private, in your subnets; the app's primary database. Deletion protection is on by default.
- **Amazon S3**: four buckets (test cases, payloads, exports, ingestion) plus an optional ClickHouse backup bucket. All are private, encrypted and versioned; objects left in the ingestion bucket expire after a day.
- **App identity**: an IAM role bound to the app's Kubernetes ServiceAccount through an **EKS Pod Identity association** (no access keys, no OIDC/IRSA).
- **Code executor** _(optional, on by default)_: a sandboxed Lambda for code-based metrics.
- **Secrets Manager** _(optional)_: an empty secret + Pod Identity for the External Secrets Operator.
- **ElastiCache for Redis** _(optional)_: managed Redis instead of the in-cluster one, with `maxmemory-policy noeviction` as the app's job queues require.

ClickHouse and Redis run inside the cluster by default (the Helm chart installs them). Cluster add-ons like an ingress controller, cert-manager, or the External Secrets Operator are environment choices and are **not** installed here: the module builds infrastructure only, and the Helm chart deploys the application.

## Prerequisites

- `terraform` ≥ 1.5, the `aws` CLI, `kubectl`, and `helm` ≥ 3.8.
- AWS credentials (`aws configure` / SSO) allowed to create EKS, RDS, S3, ElastiCache, Lambda, Secrets Manager and IAM resources.
- An **existing VPC** with **two private subnets in different AZs** (with outbound internet via a NAT gateway, so nodes can pull images). Need to create one? See [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/aws).

## Usage

```hcl
provider "aws" {
  region = "us-east-1"
}

module "confident_ai" {
  source  = "confident-ai/confident-ai/aws"
  version = "~> 0.2"

  confident_vpc_id             = "vpc-0abc1234def567890"
  confident_private_subnet_ids = ["subnet-0aaa1111bbbb22223", "subnet-0ccc3333dddd44445"]

  confident_environment      = "prod"
  confident_environment_code = "p"

  confident_public_eks          = true
  confident_public_access_cidrs = ["203.0.113.0/24"]

  confident_code_executor_lambda_image_uri = "<image URI provided by Confident AI>"
}

output "helm_values" {
  value = module.confident_ai.helm_values
}

output "database_url" {
  value     = module.confident_ai.database_url
  sensitive = true
}
```

```bash
terraform init
terraform apply
eval "$(terraform output -raw configure_kubectl)"
```

The AWS region comes from the provider (there is no region variable). Two runnable configurations live in [`examples/`](./examples):

- [`examples/quickstart`](./examples/quickstart): the minimum inputs.
- [`examples/complete`](./examples/complete): every feature on, sized for production.

For an end-to-end walkthrough that also creates the network, see [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/aws).

## Deploying the application

This module is infrastructure only. The `helm_values` output is a YAML values file for the `confident-ai` Helm chart that covers everything the module created:

| Created by the module | Helm values set by `helm_values` |
| --- | --- |
| Always | `config.cloudProvider: AWS`, `serviceAccount.create`/`name` (matching the Pod Identity association), `storage.testCasesBucket`, `payloadsBucket`, `exportsBucket`, `ingestionBucket`, `ingestionBucketRegion`, `storage.aws.region` |
| Code executor | `codeExecutor.provider: AWS_LAMBDA`, `codeExecutor.aws.lambdaFunctionName`, `lambdaRegion` |
| Managed Redis | `redis.internal: false`, `redis.externalUrl` |
| Secrets Manager | `secrets.externalSecrets` (`enabled`, `provider: aws`, `createStore`, `remoteKey`, `aws.region`) |
| ClickHouse backup bucket | `clickhouse.backup` (`enabled`, `provider: s3`, `s3.bucket`, `s3.region`, `serviceAccountName`) |

Write it to a file and pass it to the chart before your own values file, which carries the URLs, ingress and everything else that is yours to choose:

```bash
terraform output -raw helm_values > values.terraform.yaml
```

`helm_values` never contains a secret. Supply `DATABASE_URL` from the sensitive `database_url` output in one of two ways:

- **Chart-managed Secret** (Secrets Manager off): pass it at install time.

  ```bash
  helm install confident-ai oci://<chart registry>/confident-ai -n confident-ai --create-namespace \
    -f values.terraform.yaml -f values.yaml \
    --set-string secrets.data.DATABASE_URL="$(terraform output -raw database_url)"
  ```

- **Secrets Manager** (`confident_create_secrets_manager = true`): `helm_values` turns on `secrets.externalSecrets`, so store `DATABASE_URL` and the chart's other secret keys as properties of the JSON secret named by `secrets_manager_secret_name` (see [`examples/complete`](./examples/complete)), then install with `-f values.terraform.yaml -f values.yaml`. The External Secrets Operator must run as `confident_eso_service_account_name` in `confident_service_account_namespace`, which is the ServiceAccount the module's Pod Identity association targets.

Because the app uses EKS Pod Identity, its ServiceAccount needs **no** annotation. `app_role_arn` names the role if you need it elsewhere. Install the chart into `confident_service_account_namespace` (default `confident-ai`) and keep `serviceAccount.name` as `helm_values` sets it, or the Pod Identity association will not match.

Full walkthrough (secrets, ingress, managed Redis, code executor): [the self-hosting guide](https://www.confident-ai.com/docs/self-hosting/aws).

## Upgrading from 0.1.x to 0.2.0

0.2.0 keeps every 0.1 input and output, and nothing that holds data is replaced or destroyed. Bump the version, run `terraform init -upgrade`, move two security group rules in the state (below), then review the plan before you apply:

```hcl
module "confident_ai" {
  source  = "confident-ai/confident-ai/aws"
  version = "~> 0.2"
  # ...
}
```

The plan for an existing install shows:

| Change | What the plan does |
| --- | --- |
| Exports and ingestion buckets | **Creates** two buckets with their public access block, encryption and versioning, plus a lifecycle rule on the ingestion bucket. The app role's inline policy is **updated in place** to cover them. |
| RDS deletion protection on by default | **Updates in place**: `deletion_protection = true`, `skip_final_snapshot = false` and a `final_snapshot_identifier`. No restart. |
| EKS deletion protection on by default | **Updates in place** on the cluster. |
| Managed Redis (if enabled) | **Creates** a parameter group with `maxmemory-policy noeviction` and **updates** the replication group in place to use it. `maxmemory-policy` is a dynamic parameter, so no reboot; ElastiCache may apply the association during the next maintenance window. |
| `helm_values` | Now built with `yamlencode` and covers every resource the module created. Re-render your values file and upgrade the chart release so it picks up the new buckets. |

**Move the node security group rules.** The rules that let the EKS nodes reach PostgreSQL and Redis are now keyed `eks_nodes` instead of by the node security group ID, so a fresh install plans before the cluster exists. Move them once, replacing `confident_ai` with your module name:

```sh
terraform state list | grep -E 'ingress_rule\.(postgres|redis)_sg'
terraform state mv \
  'module.confident_ai.module.storage.aws_vpc_security_group_ingress_rule.postgres_sg["sg-0123456789abcdef0"]' \
  'module.confident_ai.module.storage.aws_vpc_security_group_ingress_rule.postgres_sg["eks_nodes"]'
terraform state mv \
  'module.confident_ai.module.storage.aws_vpc_security_group_ingress_rule.redis_sg["sg-0123456789abcdef0"]' \
  'module.confident_ai.module.storage.aws_vpc_security_group_ingress_rule.redis_sg["eks_nodes"]'
```

Use the IDs the first command prints. The Redis rule exists only with `confident_managed_redis_enabled = true`. If you skip the move, the plan replaces both rules: the nodes lose database access for a few seconds, and the apply can fail with `InvalidPermission.Duplicate`; running it again finishes it.

To keep the 0.1 behaviour of a setting, set its input explicitly: `confident_rds_deletion_protection = false`, `confident_eks_deletion_protection = false`. `confident_public_access_cidrs` defaults to `["0.0.0.0/0"]`, the same as 0.1, so the public endpoint is unchanged until you narrow it.

With deletion protection on, `terraform destroy` stops at RDS and the EKS cluster. Set both inputs to `false`, apply, then destroy.

## Notes

- **EKS Pod Identity, never OIDC/IRSA**: the app and ESO get IAM via `aws_eks_pod_identity_association`; the Helm ServiceAccount carries no annotation.
- **Composed root**: the cluster name flows into the storage layer's Pod Identity associations, so Terraform sequences cluster creation first. You can also consume a single layer directly, e.g. `source = "confident-ai/confident-ai/aws//modules/storage"`.
- **Code executor** is created by default; set `confident_code_executor_enabled = false` to skip it, otherwise `confident_code_executor_lambda_image_uri` (provided by Confident AI) is required.
- **Secrets Manager**, when enabled, creates an _empty_ secret named `<app>-<env>-<confident_secrets_name>-secret`; you populate it out-of-band.
- The database password is generated and exposed only through the sensitive `database_url` output.

## Development

Run the same checks as CI before opening a pull request:

```bash
terraform fmt -check -recursive
terraform init -backend=false && terraform validate
terraform test
tflint --init && tflint --recursive
trivy config --exit-code 1 .
terraform-docs -c .terraform-docs.yml . && terraform-docs -c .terraform-docs.yml examples/quickstart && terraform-docs -c .terraform-docs.yml examples/complete
```

`terraform test` plans against mock providers, so it needs no AWS credentials. The Inputs and Outputs below are generated by terraform-docs; edit the descriptions in `variables.tf` and `outputs.tf`, not the tables.

<!-- BEGIN_TF_DOCS -->
### Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.5 |
| aws | >= 6.0 |
| random | >= 3.5 |

### Providers

No providers.

### Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| eks | ./modules/eks | n/a |
| lambda | ./modules/lambda | n/a |
| storage | ./modules/storage | n/a |

### Resources

No resources.

### Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| confident\_private\_subnet\_ids | Existing private subnets for EKS and RDS (>= 2, different AZs). | `list(string)` | n/a | yes |
| confident\_vpc\_id | Existing VPC to deploy into. | `string` | n/a | yes |
| confident\_application\_code | Short application code used in compact names (RDS identifier, node group). | `string` | `"cai"` | no |
| confident\_application\_name | Application name used as the prefix of every resource name: <application>-<environment>-... | `string` | `"confidentai"` | no |
| confident\_clickhouse\_backup\_bucket\_enabled | Create a bucket for the chart's nightly ClickHouse backups and grant the app identity access to it. | `bool` | `false` | no |
| confident\_clickhouse\_backup\_bucket\_name | Name segment of the ClickHouse backup bucket: <application>-<environment>-<value>-bucket. | `string` | `"chbackups"` | no |
| confident\_cloudwatch\_logs\_retention\_in\_days | Retention of the EKS control plane log group, in days. | `number` | `30` | no |
| confident\_code\_executor\_enabled | Create the sandboxed code-executor Lambda used by code-based metrics. | `bool` | `true` | no |
| confident\_code\_executor\_lambda\_image\_uri | Container image URI for the code-executor Lambda. Required when confident\_code\_executor\_enabled=true. | `string` | `""` | no |
| confident\_code\_executor\_lambda\_memory\_size | Code-executor Lambda memory, in MiB. | `number` | `512` | no |
| confident\_code\_executor\_lambda\_timeout | Code-executor Lambda timeout, in seconds. | `number` | `300` | no |
| confident\_create\_secrets\_manager | Create an EMPTY Secrets Manager secret + Pod Identity for ESO (no values written). | `bool` | `false` | no |
| confident\_database\_ingress\_cidrs | Extra CIDRs allowed to reach the DB (the cluster node SG is allowed automatically). | `list(string)` | `[]` | no |
| confident\_database\_type | Database type code used in the RDS identifier. | `string` | `"pos"` | no |
| confident\_eks\_admin\_arn | Optional IAM principal ARN granted cluster-admin through an EKS access entry. | `string` | `""` | no |
| confident\_eks\_deletion\_protection | Block deletion of the EKS cluster, which holds the in-cluster ClickHouse and Redis volumes. Set to false and apply before destroying the cluster. | `bool` | `true` | no |
| confident\_environment | Environment name used in resource names, e.g. prod or stage. | `string` | `"stage"` | no |
| confident\_environment\_code | One-letter environment code used in compact names, e.g. p or s. | `string` | `"s"` | no |
| confident\_eso\_service\_account\_name | ServiceAccount of the External Secrets Operator that gets read access to the secret through Pod Identity. | `string` | `"external-secrets-sa"` | no |
| confident\_exports\_bucket | Name segment of the exports bucket that holds generated CSV/JSONL exports: <application>-<environment>-<value>-bucket. | `string` | `"exports"` | no |
| confident\_ingestion\_bucket | Name segment of the ingestion bucket that stages transient trace payloads between the API and the ingestion worker: <application>-<environment>-<value>-bucket. | `string` | `"ingestion"` | no |
| confident\_ingestion\_bucket\_expiration\_days | Days after which objects left in the ingestion bucket expire. The ingestion worker deletes payloads once a trace is stored, so this only clears failed or superseded batches. | `number` | `1` | no |
| confident\_kubernetes\_version | EKS Kubernetes version. | `string` | `"1.36"` | no |
| confident\_managed\_redis\_enabled | Provision ElastiCache for Redis instead of the chart's in-cluster Redis. | `bool` | `false` | no |
| confident\_node\_ami\_release\_version | Pinned EKS AMI release version for the managed node group. | `string` | `"1.36.2-20260818"` | no |
| confident\_node\_ami\_type | AMI type for the managed node group. | `string` | `"AL2023_x86_64_STANDARD"` | no |
| confident\_node\_disk\_size | Root volume size of each node, in GiB. | `number` | `100` | no |
| confident\_node\_group\_desired\_size | Desired number of nodes. | `number` | `6` | no |
| confident\_node\_group\_max\_size | Maximum number of nodes. | `number` | `8` | no |
| confident\_node\_group\_min\_size | Minimum number of nodes. | `number` | `4` | no |
| confident\_node\_instance\_types | Instance types for the managed node group. | `list(string)` | ```[ "m6i.2xlarge" ]``` | no |
| confident\_payloads\_bucket | Name segment of the payloads bucket: <application>-<environment>-<value>-bucket. | `string` | `"payloads"` | no |
| confident\_psql\_db\_name | Name of the application database. | `string` | `"confident_db"` | no |
| confident\_psql\_instance\_class | RDS instance class. | `string` | `"db.t4g.large"` | no |
| confident\_psql\_password | PostgreSQL password. Leave empty to auto-generate a random one. | `string` | `""` | no |
| confident\_psql\_security\_group\_name | Name segment of the PostgreSQL security group: <application>-<environment>-<value>-sg. | `string` | `"confident"` | no |
| confident\_psql\_username | PostgreSQL master username. | `string` | `"confident"` | no |
| confident\_psql\_version | PostgreSQL engine version. | `string` | `"17"` | no |
| confident\_public\_access\_cidrs | CIDR blocks allowed to reach the EKS public API endpoint when confident\_public\_eks is true. Narrow it to your office or VPN ranges. | `list(string)` | ```[ "0.0.0.0/0" ]``` | no |
| confident\_public\_eks | Expose the EKS API server on a public endpoint (private access is always on). Needed to run kubectl and helm from outside the VPC. | `bool` | `false` | no |
| confident\_rds\_allocated\_storage | Initial RDS storage, in GiB. | `number` | `20` | no |
| confident\_rds\_backup\_retention\_period | Days of automated RDS backups to keep. | `number` | `7` | no |
| confident\_rds\_deletion\_protection | Block deletion of the RDS instance and take a final snapshot when it is destroyed. Set to false and apply before destroying the instance. | `bool` | `true` | no |
| confident\_rds\_max\_allocated\_storage | Upper limit for RDS storage autoscaling, in GiB. | `number` | `100` | no |
| confident\_rds\_multi\_az | Run RDS as a Multi-AZ deployment. | `bool` | `true` | no |
| confident\_redis\_engine\_version | ElastiCache Redis engine version. | `string` | `"7.1"` | no |
| confident\_redis\_node\_type | ElastiCache node type. | `string` | `"cache.t4g.small"` | no |
| confident\_redis\_num\_cache\_clusters | Number of Redis nodes; more than 1 adds replicas with automatic failover. | `number` | `1` | no |
| confident\_region\_prefix | Region prefix used in compact names (RDS identifier, node group). | `string` | `"deaw"` | no |
| confident\_secrets\_name | Name segment of the Secrets Manager secret: <application>-<environment>-<value>-secret. | `string` | `"confident"` | no |
| confident\_service\_account\_name | Name of the app ServiceAccount the Pod Identity association targets (Helm serviceAccount.name). Matches the chart's fullnameOverride=confident. | `string` | `"confident"` | no |
| confident\_service\_account\_namespace | Namespace of the app ServiceAccount the Pod Identity association targets (Helm release namespace). | `string` | `"confident-ai"` | no |
| confident\_tags | Tags added to every resource that supports them. | `map(string)` | `{}` | no |
| confident\_test\_cases\_bucket | Name segment of the test cases bucket: <application>-<environment>-<value>-bucket. | `string` | `"testcases"` | no |

### Outputs

| Name | Description |
| ---- | ----------- |
| app\_role\_arn | IAM role the app assumes through its EKS Pod Identity association. |
| clickhouse\_backup\_bucket | ClickHouse backup bucket (Helm clickhouse.backup.s3.bucket; null unless confident\_clickhouse\_backup\_bucket\_enabled=true). |
| cluster\_endpoint | EKS API server endpoint. |
| cluster\_name | EKS cluster name. |
| code\_executor\_function\_name | Helm codeExecutor.aws.lambdaFunctionName (null when disabled). |
| configure\_kubectl | Command to point kubectl at the cluster. |
| database\_url | PostgreSQL connection string (Helm secrets.data.DATABASE\_URL). |
| exports\_bucket | Exports bucket (Helm storage.exportsBucket). |
| helm\_values | Helm values for everything this module provisions, as YAML: pass it to the chart with -f. Holds no secrets: supply DATABASE\_URL from the sensitive database\_url output through secrets.data or the Secrets Manager secret. |
| ingestion\_bucket | Ingestion bucket (Helm storage.ingestionBucket). |
| payloads\_bucket | Payloads bucket (Helm storage.payloadsBucket). |
| redis\_url | Managed Redis URL (Helm redis.externalUrl; null unless confident\_managed\_redis\_enabled=true). |
| region | AWS region the resources were created in (Helm storage.aws.region). |
| secrets\_manager\_secret\_name | Helm externalSecrets.remoteKey (null unless confident\_create\_secrets\_manager=true). |
| test\_cases\_bucket | Test cases bucket (Helm storage.testCasesBucket). |
<!-- END_TF_DOCS -->
