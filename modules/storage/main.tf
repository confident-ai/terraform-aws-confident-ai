data "aws_region" "current" {}

locals {
  name = "${var.confident_application_name}-${var.confident_environment}"

  db_identifier = "${var.confident_region_prefix}d${var.confident_database_type}${var.confident_application_code}${var.confident_environment_code}001"

  buckets = merge(
    {
      test_cases = "${local.name}-${var.confident_test_cases_bucket}-bucket"
      payloads   = "${local.name}-${var.confident_payloads_bucket}-bucket"
      exports    = "${local.name}-${var.confident_exports_bucket}-bucket"
      ingestion  = "${local.name}-${var.confident_ingestion_bucket}-bucket"
    },
    var.confident_clickhouse_backup_bucket_enabled ? {
      clickhouse_backup = "${local.name}-${var.confident_clickhouse_backup_bucket_name}-bucket"
    } : {},
  )

  secrets_manager_name = "${local.name}-${var.confident_secrets_name}-secret"

  redis_major_version    = tonumber(split(".", var.confident_redis_engine_version)[0])
  redis_parameter_family = local.redis_major_version >= 7 ? "redis${local.redis_major_version}" : "redis${local.redis_major_version}.x"
}

locals {
  postgres_password = coalesce(var.confident_psql_password, one(random_password.postgres[*].result))
}

resource "random_password" "postgres" {
  count   = var.confident_psql_password == "" ? 1 : 0
  length  = 24
  special = false
}


resource "aws_db_subnet_group" "this" {
  name       = local.db_identifier
  subnet_ids = var.confident_database_subnet_ids
  tags       = var.confident_tags
}

resource "aws_security_group" "postgres" {
  name        = "${local.name}-${var.confident_psql_security_group_name}-sg"
  description = "Confident AI PostgreSQL access on 5432"
  vpc_id      = var.confident_vpc_id
  tags        = var.confident_tags
}

resource "aws_vpc_security_group_ingress_rule" "postgres_cidr" {
  for_each          = toset(var.confident_database_ingress_cidrs)
  security_group_id = aws_security_group.postgres.id
  cidr_ipv4         = each.value
  from_port         = 5432
  to_port           = 5432
  ip_protocol       = "tcp"
}

locals {
  database_ingress_security_groups = merge(
    { for id in var.confident_database_ingress_security_group_ids : id => id },
    var.confident_database_ingress_security_groups,
  )
}

resource "aws_vpc_security_group_ingress_rule" "postgres_sg" {
  for_each                     = local.database_ingress_security_groups
  security_group_id            = aws_security_group.postgres.id
  referenced_security_group_id = each.value
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
}

resource "aws_db_instance" "this" {
  identifier     = local.db_identifier
  engine         = "postgres"
  engine_version = var.confident_psql_version
  instance_class = var.confident_psql_instance_class

  allocated_storage     = var.confident_rds_allocated_storage
  max_allocated_storage = var.confident_rds_max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = var.confident_psql_db_name
  username = var.confident_psql_username
  password = local.postgres_password
  port     = 5432

  multi_az               = var.confident_rds_multi_az
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.postgres.id]
  publicly_accessible    = false

  backup_retention_period   = var.confident_rds_backup_retention_period
  deletion_protection       = var.confident_rds_deletion_protection
  skip_final_snapshot       = !var.confident_rds_deletion_protection
  final_snapshot_identifier = var.confident_rds_deletion_protection ? "${local.db_identifier}-final" : null
  apply_immediately         = true

  tags = var.confident_tags
}


resource "aws_s3_bucket" "this" {
  for_each = local.buckets
  bucket   = each.value
  tags     = var.confident_tags
}

resource "aws_s3_bucket_public_access_block" "this" {
  for_each                = aws_s3_bucket.this
  bucket                  = each.value.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = aws_s3_bucket.this
  bucket   = each.value.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "this" {
  for_each = aws_s3_bucket.this
  bucket   = each.value.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "ingestion" {
  bucket = aws_s3_bucket.this["ingestion"].id

  rule {
    id     = "expire-transient-payloads"
    status = "Enabled"

    filter {}

    expiration {
      days = var.confident_ingestion_bucket_expiration_days
    }

    noncurrent_version_expiration {
      noncurrent_days = var.confident_ingestion_bucket_expiration_days
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = var.confident_ingestion_bucket_expiration_days
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}


data "aws_iam_policy_document" "pod_identity_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole", "sts:TagSession"]
    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "app" {
  name               = "${local.name}-app-podidentity"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
  tags               = var.confident_tags
}

data "aws_iam_policy_document" "app" {
  statement {
    sid       = "ListBuckets"
    effect    = "Allow"
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = [for b in aws_s3_bucket.this : b.arn]
  }

  statement {
    sid       = "ReadWriteObjects"
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = [for b in aws_s3_bucket.this : "${b.arn}/*"]
  }

  dynamic "statement" {
    for_each = var.confident_code_executor_function_arn != "" ? [1] : []
    content {
      sid       = "InvokeCodeExecutor"
      effect    = "Allow"
      actions   = ["lambda:InvokeFunction"]
      resources = [var.confident_code_executor_function_arn]
    }
  }
}

resource "aws_iam_role_policy" "app" {
  name   = "app-access"
  role   = aws_iam_role.app.id
  policy = data.aws_iam_policy_document.app.json
}

resource "aws_eks_pod_identity_association" "app" {
  cluster_name    = var.confident_cluster_name
  namespace       = var.confident_service_account_namespace
  service_account = var.confident_service_account_name
  role_arn        = aws_iam_role.app.arn
}


resource "aws_secretsmanager_secret" "app" {
  count = var.confident_create_secrets_manager ? 1 : 0
  name  = local.secrets_manager_name
  tags  = var.confident_tags
}

data "aws_iam_policy_document" "eso_read" {
  count = var.confident_create_secrets_manager ? 1 : 0
  statement {
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [aws_secretsmanager_secret.app[0].arn]
  }
}

resource "aws_iam_role" "eso" {
  count              = var.confident_create_secrets_manager ? 1 : 0
  name               = "${local.name}-extsecrets-podidentity"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
  tags               = var.confident_tags
}

resource "aws_iam_role_policy" "eso" {
  count  = var.confident_create_secrets_manager ? 1 : 0
  name   = "secretsmanager-read"
  role   = aws_iam_role.eso[0].id
  policy = data.aws_iam_policy_document.eso_read[0].json
}

resource "aws_eks_pod_identity_association" "eso" {
  count           = var.confident_create_secrets_manager ? 1 : 0
  cluster_name    = var.confident_cluster_name
  namespace       = var.confident_service_account_namespace
  service_account = var.confident_eso_service_account_name
  role_arn        = aws_iam_role.eso[0].arn
}


resource "aws_elasticache_subnet_group" "redis" {
  count      = var.confident_managed_redis_enabled ? 1 : 0
  name       = "${local.name}-redis"
  subnet_ids = var.confident_database_subnet_ids
  tags       = var.confident_tags
}

resource "aws_security_group" "redis" {
  count       = var.confident_managed_redis_enabled ? 1 : 0
  name        = "${local.name}-redis-sg"
  description = "Confident AI Redis access on 6379"
  vpc_id      = var.confident_vpc_id
  tags        = var.confident_tags
}

resource "aws_vpc_security_group_ingress_rule" "redis_cidr" {
  for_each          = var.confident_managed_redis_enabled ? toset(var.confident_database_ingress_cidrs) : toset([])
  security_group_id = aws_security_group.redis[0].id
  cidr_ipv4         = each.value
  from_port         = 6379
  to_port           = 6379
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "redis_sg" {
  for_each                     = var.confident_managed_redis_enabled ? local.database_ingress_security_groups : {}
  security_group_id            = aws_security_group.redis[0].id
  referenced_security_group_id = each.value
  from_port                    = 6379
  to_port                      = 6379
  ip_protocol                  = "tcp"
}

locals {
  region = data.aws_region.current.region

  helm_values = merge(
    {
      serviceAccount = {
        create = true
        name   = var.confident_service_account_name
      }
      config = {
        cloudProvider = "AWS"
      }
      storage = {
        testCasesBucket       = aws_s3_bucket.this["test_cases"].bucket
        payloadsBucket        = aws_s3_bucket.this["payloads"].bucket
        exportsBucket         = aws_s3_bucket.this["exports"].bucket
        ingestionBucket       = aws_s3_bucket.this["ingestion"].bucket
        ingestionBucketRegion = local.region
        aws = {
          region = local.region
        }
      }
    },
    var.confident_code_executor_function_arn != "" ? {
      codeExecutor = {
        provider = "AWS_LAMBDA"
        aws = {
          lambdaFunctionName = element(split(":", var.confident_code_executor_function_arn), 6)
          lambdaRegion       = local.region
        }
      }
    } : {},
    var.confident_managed_redis_enabled ? {
      redis = {
        internal    = false
        externalUrl = "redis://${aws_elasticache_replication_group.redis[0].primary_endpoint_address}:6379"
      }
    } : {},
    var.confident_create_secrets_manager ? {
      secrets = {
        externalSecrets = {
          enabled     = true
          provider    = "aws"
          createStore = true
          remoteKey   = aws_secretsmanager_secret.app[0].name
          aws = {
            region = local.region
          }
        }
      }
    } : {},
    var.confident_clickhouse_backup_bucket_enabled ? {
      clickhouse = {
        backup = {
          enabled            = true
          provider           = "s3"
          serviceAccountName = var.confident_service_account_name
          s3 = {
            bucket = aws_s3_bucket.this["clickhouse_backup"].bucket
            region = local.region
          }
        }
      }
    } : {},
  )
}

resource "aws_elasticache_parameter_group" "redis" {
  count       = var.confident_managed_redis_enabled ? 1 : 0
  name        = "${local.name}-redis-${replace(local.redis_parameter_family, ".", "-")}"
  family      = local.redis_parameter_family
  description = "Confident AI Redis: BullMQ requires noeviction"

  parameter {
    name  = "maxmemory-policy"
    value = "noeviction"
  }

  tags = var.confident_tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_elasticache_replication_group" "redis" {
  count                = var.confident_managed_redis_enabled ? 1 : 0
  replication_group_id = "${local.name}-redis"
  description          = "Confident AI Redis"

  engine             = "redis"
  engine_version     = var.confident_redis_engine_version
  node_type          = var.confident_redis_node_type
  num_cache_clusters = var.confident_redis_num_cache_clusters
  port               = 6379

  parameter_group_name       = aws_elasticache_parameter_group.redis[0].name
  subnet_group_name          = aws_elasticache_subnet_group.redis[0].name
  security_group_ids         = [aws_security_group.redis[0].id]
  at_rest_encryption_enabled = true
  transit_encryption_enabled = false
  automatic_failover_enabled = var.confident_redis_num_cache_clusters > 1

  tags = var.confident_tags
}
