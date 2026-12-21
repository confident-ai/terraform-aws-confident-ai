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

run "managed_redis_uses_noeviction" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_managed_redis_enabled = true
  }

  assert {
    condition     = aws_elasticache_parameter_group.redis[0].family == "redis7"
    error_message = "Redis 7.x must use the redis7 parameter group family."
  }

  assert {
    condition = anytrue([
      for p in aws_elasticache_parameter_group.redis[0].parameter : p.name == "maxmemory-policy" && p.value == "noeviction"
    ])
    error_message = "BullMQ requires maxmemory-policy noeviction."
  }

  assert {
    condition     = aws_elasticache_replication_group.redis[0].parameter_group_name == aws_elasticache_parameter_group.redis[0].name
    error_message = "The replication group must use the noeviction parameter group."
  }

  assert {
    condition     = aws_elasticache_parameter_group.redis[0].name == "confidentai-stage-redis-redis7"
    error_message = "The parameter group name must carry the family so an engine upgrade can create the next one first."
  }

  assert {
    condition     = aws_elasticache_replication_group.redis[0].replication_group_id == "confidentai-stage-redis"
    error_message = "The replication group id must not change, or ElastiCache replaces the cluster."
  }

  assert {
    condition     = aws_elasticache_replication_group.redis[0].port == 6379 && aws_elasticache_replication_group.redis[0].engine == "redis"
    error_message = "Port and engine must not change, or ElastiCache replaces the cluster."
  }
}

run "redis_6_uses_the_dotted_family" {
  command = plan

  module {
    source = "./modules/storage"
  }

  variables {
    confident_managed_redis_enabled = true
    confident_redis_engine_version  = "6.2"
  }

  assert {
    condition     = aws_elasticache_parameter_group.redis[0].family == "redis6.x" && aws_elasticache_parameter_group.redis[0].name == "confidentai-stage-redis-redis6-x"
    error_message = "Redis 6.x must use the redis6.x parameter group family."
  }
}

run "no_parameter_group_without_managed_redis" {
  command = plan

  module {
    source = "./modules/storage"
  }

  assert {
    condition     = length(aws_elasticache_parameter_group.redis) == 0 && length(aws_elasticache_replication_group.redis) == 0
    error_message = "Nothing Redis-related may be created unless confident_managed_redis_enabled is true."
  }
}
