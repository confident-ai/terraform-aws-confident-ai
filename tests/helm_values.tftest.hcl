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
  confident_vpc_id             = "vpc-0123456789abcdef0"
  confident_private_subnet_ids = ["subnet-0aaaaaaaaaaaaaaaa", "subnet-0bbbbbbbbbbbbbbbb"]
}

run "minimal_install" {
  command = plan

  variables {
    confident_code_executor_enabled = false
  }

  assert {
    condition     = can(yamldecode(output.helm_values))
    error_message = "helm_values must be valid YAML."
  }

  assert {
    condition     = toset(keys(yamldecode(output.helm_values))) == toset(["serviceAccount", "config", "storage"])
    error_message = "With every optional feature off, helm_values must only set serviceAccount, config and storage."
  }

  assert {
    condition     = yamldecode(output.helm_values).config.cloudProvider == "AWS"
    error_message = "helm_values must select AWS storage."
  }

  assert {
    condition = yamldecode(output.helm_values).serviceAccount == {
      create = true
      name   = "confident"
    }
    error_message = "The chart's ServiceAccount must match the Pod Identity association and carry no annotation."
  }

  assert {
    condition = yamldecode(output.helm_values).storage == {
      testCasesBucket       = "confidentai-stage-testcases-bucket"
      payloadsBucket        = "confidentai-stage-payloads-bucket"
      exportsBucket         = "confidentai-stage-exports-bucket"
      ingestionBucket       = "confidentai-stage-ingestion-bucket"
      ingestionBucketRegion = "us-east-1"
      aws = {
        region = "us-east-1"
      }
    }
    error_message = "helm_values must point the chart at all four buckets in the module's region."
  }
}

run "every_feature_on" {
  command = plan

  variables {
    confident_code_executor_lambda_image_uri   = "123456789012.dkr.ecr.us-east-1.amazonaws.com/code-sandbox:2.0.0"
    confident_managed_redis_enabled            = true
    confident_create_secrets_manager           = true
    confident_clickhouse_backup_bucket_enabled = true
    confident_psql_password                    = "do-not-leak-this-password"
  }

  assert {
    condition     = toset(keys(yamldecode(output.helm_values))) == toset(["serviceAccount", "config", "storage", "codeExecutor", "redis", "secrets", "clickhouse"])
    error_message = "With every feature on, helm_values must configure the code executor, Redis, External Secrets and ClickHouse backups."
  }

  assert {
    condition = yamldecode(output.helm_values).codeExecutor == {
      provider = "AWS_LAMBDA"
      aws = {
        lambdaFunctionName = "confidentai-stage-codesandbox"
        lambdaRegion       = "us-east-1"
      }
    }
    error_message = "helm_values must point the chart at the code-executor Lambda."
  }

  assert {
    condition = yamldecode(output.helm_values).redis == {
      internal    = false
      externalUrl = "redis://confidentai-stage-redis.abc123.ng.0001.use1.cache.amazonaws.com:6379"
    }
    error_message = "helm_values must switch the chart to the managed Redis."
  }

  assert {
    condition     = yamldecode(output.helm_values).redis.externalUrl == output.redis_url
    error_message = "helm_values and redis_url must agree."
  }

  assert {
    condition = yamldecode(output.helm_values).secrets == {
      externalSecrets = {
        enabled     = true
        provider    = "aws"
        createStore = true
        remoteKey   = "confidentai-stage-confident-secret"
        aws = {
          region = "us-east-1"
        }
      }
    }
    error_message = "helm_values must read the app Secret from the Secrets Manager secret through External Secrets."
  }

  assert {
    condition = yamldecode(output.helm_values).clickhouse == {
      backup = {
        enabled            = true
        provider           = "s3"
        serviceAccountName = "confident"
        s3 = {
          bucket = "confidentai-stage-chbackups-bucket"
          region = "us-east-1"
        }
      }
    }
    error_message = "helm_values must send ClickHouse backups to the backup bucket as the app identity."
  }

  assert {
    condition     = !strcontains(output.helm_values, "do-not-leak-this-password") && !strcontains(output.helm_values, "postgresql://")
    error_message = "helm_values must never carry the database password or DATABASE_URL."
  }
}

run "code_executor_follows_its_flag" {
  command = plan

  variables {
    confident_code_executor_lambda_image_uri = "123456789012.dkr.ecr.us-east-1.amazonaws.com/code-sandbox:2.0.0"
  }

  assert {
    condition     = yamldecode(output.helm_values).codeExecutor.provider == "AWS_LAMBDA"
    error_message = "The code executor is on by default, so helm_values must configure it."
  }

  assert {
    condition     = !contains(keys(yamldecode(output.helm_values)), "redis")
    error_message = "Without managed Redis the chart must keep its bundled Redis."
  }
}
