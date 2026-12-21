mock_provider "aws" {
  source          = "./tests/mocks/aws"
  override_during = plan
}

mock_provider "random" {}
mock_provider "tls" {}
mock_provider "time" {}
mock_provider "null" {}
mock_provider "cloudinit" {}

variables {
  confident_vpc_id                         = "vpc-0123456789abcdef0"
  confident_private_subnet_ids             = ["subnet-0aaaaaaaaaaaaaaaa", "subnet-0bbbbbbbbbbbbbbbb"]
  confident_code_executor_lambda_image_uri = "123456789012.dkr.ecr.us-east-1.amazonaws.com/code-sandbox:2.0.0"
  confident_managed_redis_enabled          = true
  confident_create_secrets_manager         = true

  confident_clickhouse_backup_bucket_enabled = true

  confident_database_subnet_ids                 = ["subnet-0aaaaaaaaaaaaaaaa", "subnet-0bbbbbbbbbbbbbbbb"]
  confident_database_ingress_security_group_ids = ["sg-0fedcba9876543210"]
  confident_cluster_name                        = "confidentai-stage-eks"
}

run "root_outputs_keep_their_0_1_names" {
  command = plan

  assert {
    condition     = output.cluster_name == "confidentai-stage-eks"
    error_message = "The EKS cluster name changed, which would replace the cluster."
  }

  assert {
    condition     = output.test_cases_bucket == "confidentai-stage-testcases-bucket" && output.payloads_bucket == "confidentai-stage-payloads-bucket"
    error_message = "An existing bucket name changed, which would replace the bucket."
  }

  assert {
    condition     = output.clickhouse_backup_bucket == "confidentai-stage-chbackups-bucket"
    error_message = "The ClickHouse backup bucket name changed, which would replace the bucket."
  }

  assert {
    condition     = output.code_executor_function_name == "confidentai-stage-codesandbox"
    error_message = "The code-executor Lambda name changed, which would replace the function."
  }

  assert {
    condition     = output.secrets_manager_secret_name == "confidentai-stage-confident-secret"
    error_message = "The Secrets Manager secret name changed, which would replace the secret."
  }

  assert {
    condition     = output.redis_url == "redis://confidentai-stage-redis.abc123.ng.0001.use1.cache.amazonaws.com:6379"
    error_message = "redis_url must keep its redis://<primary endpoint>:6379 shape."
  }

  assert {
    condition     = output.configure_kubectl == "aws eks update-kubeconfig --name confidentai-stage-eks --region us-east-1"
    error_message = "configure_kubectl must keep its shape."
  }
}

run "storage_resources_keep_their_0_1_names" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_managed_redis_enabled  = true
    confident_create_secrets_manager = true
  }

  assert {
    condition     = aws_db_instance.this.identifier == "deawdposcais001" && aws_db_subnet_group.this.name == "deawdposcais001"
    error_message = "The RDS identifier or subnet group name changed, which would replace the database."
  }

  assert {
    condition = (
      aws_db_instance.this.engine == "postgres" &&
      aws_db_instance.this.db_name == "confident_db" &&
      aws_db_instance.this.username == "confident" &&
      aws_db_instance.this.storage_encrypted &&
      aws_db_instance.this.port == 5432
    )
    error_message = "An RDS attribute that forces replacement changed."
  }

  assert {
    condition     = aws_security_group.postgres.name == "confidentai-stage-confident-sg"
    error_message = "The PostgreSQL security group name changed, which would replace it."
  }

  assert {
    condition = (
      aws_s3_bucket.this["test_cases"].bucket == "confidentai-stage-testcases-bucket" &&
      aws_s3_bucket.this["payloads"].bucket == "confidentai-stage-payloads-bucket"
    )
    error_message = "An existing bucket name or for_each key changed, which would replace the bucket."
  }

  assert {
    condition     = aws_iam_role.app.name == "confidentai-stage-app-podidentity" && aws_iam_role_policy.app.name == "app-access"
    error_message = "The app role or its inline policy name changed, which would replace them."
  }

  assert {
    condition = (
      aws_eks_pod_identity_association.app.cluster_name == "confidentai-stage-eks" &&
      aws_eks_pod_identity_association.app.namespace == "confident-ai" &&
      aws_eks_pod_identity_association.app.service_account == "confident"
    )
    error_message = "The app Pod Identity association changed, which would replace it."
  }

  assert {
    condition = (
      aws_secretsmanager_secret.app[0].name == "confidentai-stage-confident-secret" &&
      aws_iam_role.eso[0].name == "confidentai-stage-extsecrets-podidentity" &&
      aws_iam_role_policy.eso[0].name == "secretsmanager-read" &&
      aws_eks_pod_identity_association.eso[0].service_account == "external-secrets-sa"
    )
    error_message = "A Secrets Manager or ESO resource name changed, which would replace it."
  }

  assert {
    condition = (
      aws_elasticache_subnet_group.redis[0].name == "confidentai-stage-redis" &&
      aws_security_group.redis[0].name == "confidentai-stage-redis-sg" &&
      aws_elasticache_replication_group.redis[0].replication_group_id == "confidentai-stage-redis"
    )
    error_message = "A Redis resource name changed, which would replace it."
  }
}

run "rds_is_protected_by_default" {
  command = plan

  module {
    source = "./modules/storage"
  }

  assert {
    condition     = aws_db_instance.this.deletion_protection
    error_message = "RDS deletion protection must be on by default."
  }

  assert {
    condition     = !aws_db_instance.this.skip_final_snapshot && aws_db_instance.this.final_snapshot_identifier == "deawdposcais001-final"
    error_message = "A protected RDS instance must take a final snapshot on destroy."
  }
}

run "rds_protection_can_still_be_turned_off" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_rds_deletion_protection = false
  }

  assert {
    condition     = !aws_db_instance.this.deletion_protection && aws_db_instance.this.skip_final_snapshot && aws_db_instance.this.final_snapshot_identifier == null
    error_message = "confident_rds_deletion_protection=false must keep the 0.1 behaviour."
  }
}

run "lambda_resources_keep_their_0_1_names" {
  command = plan

  module {
    source = "./modules/lambda"
  }

  assert {
    condition = (
      aws_lambda_function.this.function_name == "confidentai-stage-codesandbox" &&
      aws_iam_role.this.name == "confidentai-stage-sandbox-role" &&
      aws_cloudwatch_log_group.this.name == "/aws/lambda/confidentai-stage-codesandbox"
    )
    error_message = "A code-executor resource name changed, which would replace it."
  }
}

run "eks_resources_keep_their_0_1_names" {
  command = plan

  module {
    source = "./modules/eks"
  }

  assert {
    condition     = aws_iam_role.ebs_csi_driver.name == "confidentai-stage-ebscsi-role"
    error_message = "The EBS CSI role name changed, which would replace it."
  }

  assert {
    condition     = output.cluster_name == "confidentai-stage-eks"
    error_message = "The EKS cluster name changed, which would replace the cluster."
  }
}
