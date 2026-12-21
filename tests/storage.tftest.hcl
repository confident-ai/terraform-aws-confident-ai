mock_provider "aws" {
  source          = "./tests/mocks/aws"
  override_during = plan
}

mock_provider "random" {}

variables {
  confident_vpc_id                              = "vpc-0123456789abcdef0"
  confident_database_subnet_ids                 = ["subnet-0aaaaaaaaaaaaaaaa", "subnet-0bbbbbbbbbbbbbbbb"]
  confident_database_ingress_security_group_ids = ["sg-0fedcba9876543210"]
  confident_cluster_name                        = "confidentai-stage-eks"
}

run "exports_and_ingestion_buckets_are_created_by_default" {
  command = plan

  module {
    source = "./modules/storage"
  }

  assert {
    condition     = aws_s3_bucket.this["exports"].bucket == "confidentai-stage-exports-bucket"
    error_message = "The exports bucket must be named <application>-<environment>-exports-bucket."
  }

  assert {
    condition     = aws_s3_bucket.this["ingestion"].bucket == "confidentai-stage-ingestion-bucket"
    error_message = "The ingestion bucket must be named <application>-<environment>-ingestion-bucket."
  }

  assert {
    condition     = output.exports_bucket == "confidentai-stage-exports-bucket" && output.ingestion_bucket == "confidentai-stage-ingestion-bucket"
    error_message = "The exports_bucket and ingestion_bucket outputs must name the new buckets."
  }

  assert {
    condition = alltrue([
      for key in ["exports", "ingestion"] :
      aws_s3_bucket_public_access_block.this[key].block_public_acls &&
      aws_s3_bucket_public_access_block.this[key].block_public_policy &&
      aws_s3_bucket_public_access_block.this[key].ignore_public_acls &&
      aws_s3_bucket_public_access_block.this[key].restrict_public_buckets
    ])
    error_message = "The new buckets must block all public access, like the existing ones."
  }

  assert {
    condition = alltrue([
      for key in ["exports", "ingestion"] :
      one(one(aws_s3_bucket_server_side_encryption_configuration.this[key].rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256"
    ])
    error_message = "The new buckets must be encrypted with SSE-S3, like the existing ones."
  }

  assert {
    condition = alltrue([
      for key in ["exports", "ingestion"] :
      one(aws_s3_bucket_versioning.this[key].versioning_configuration).status == "Enabled"
    ])
    error_message = "The new buckets must be versioned, like the existing ones."
  }

  assert {
    condition     = length(aws_s3_bucket.this) == 4
    error_message = "Without the ClickHouse backup bucket the module must create exactly four buckets."
  }
}

run "ingestion_bucket_expires_objects_after_one_day" {
  command = plan

  module {
    source = "./modules/storage"
  }

  assert {
    condition     = aws_s3_bucket_lifecycle_configuration.ingestion.bucket == aws_s3_bucket.this["ingestion"].id
    error_message = "The lifecycle rule must target the ingestion bucket."
  }

  assert {
    condition     = one(aws_s3_bucket_lifecycle_configuration.ingestion.rule).status == "Enabled"
    error_message = "The ingestion lifecycle rule must be enabled."
  }

  assert {
    condition     = one(one(aws_s3_bucket_lifecycle_configuration.ingestion.rule).expiration).days == 1
    error_message = "Ingestion objects must expire after one day by default."
  }

  assert {
    condition     = one(one(aws_s3_bucket_lifecycle_configuration.ingestion.rule).noncurrent_version_expiration).noncurrent_days == 1
    error_message = "Noncurrent versions of ingestion objects must expire too, or versioning keeps them forever."
  }

  assert {
    condition     = one(one(aws_s3_bucket_lifecycle_configuration.ingestion.rule).abort_incomplete_multipart_upload).days_after_initiation == 1
    error_message = "Incomplete multipart uploads to the ingestion bucket must be aborted."
  }
}

run "ingestion_expiration_is_configurable" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_ingestion_bucket_expiration_days = 7
  }

  assert {
    condition     = one(one(aws_s3_bucket_lifecycle_configuration.ingestion.rule).expiration).days == 7
    error_message = "confident_ingestion_bucket_expiration_days must set the expiration."
  }
}

run "ingestion_expiration_rejects_zero_days" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_ingestion_bucket_expiration_days = 0
  }

  expect_failures = [var.confident_ingestion_bucket_expiration_days]
}

run "bucket_names_follow_their_inputs" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_exports_bucket   = "exp"
    confident_ingestion_bucket = "ing"
  }

  assert {
    condition     = output.exports_bucket == "confidentai-stage-exp-bucket" && output.ingestion_bucket == "confidentai-stage-ing-bucket"
    error_message = "confident_exports_bucket and confident_ingestion_bucket must set the name segments."
  }
}

run "app_identity_can_use_every_bucket" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_clickhouse_backup_bucket_enabled = true
  }

  assert {
    condition = toset(one([
      for s in data.aws_iam_policy_document.app.statement : s.resources if s.sid == "ReadWriteObjects"
    ])) == toset([for b in aws_s3_bucket.this : "${b.arn}/*"])
    error_message = "The app role must read, write and delete objects in every bucket, the new ones included."
  }

  assert {
    condition = toset(one([
      for s in data.aws_iam_policy_document.app.statement : s.actions if s.sid == "ReadWriteObjects"
    ])) == toset(["s3:GetObject", "s3:PutObject", "s3:DeleteObject"])
    error_message = "The app role's object permissions must stay unchanged."
  }

  assert {
    condition     = length(aws_s3_bucket.this) == 5
    error_message = "With the ClickHouse backup bucket the module must create five buckets."
  }
}
