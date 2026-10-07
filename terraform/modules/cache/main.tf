resource "aws_elasticache_subnet_group" "this" {
  name       = "${var.name_prefix}-cache"
  subnet_ids = var.subnet_ids
}

resource "aws_elasticache_replication_group" "this" {
  replication_group_id       = "${var.name_prefix}-cache"
  description                = "Esports Redis cache-aside"
  engine                     = "redis"
  engine_version             = "7.1"
  node_type                  = var.node_type
  parameter_group_name       = var.cluster_mode ? "default.redis7.cluster.on" : "default.redis7"
  subnet_group_name          = aws_elasticache_subnet_group.this.name
  security_group_ids         = [var.security_group_id]
  port                       = 6379
  at_rest_encryption_enabled = true
  transit_encryption_enabled = false
  automatic_failover_enabled = var.cluster_mode
  multi_az_enabled           = var.cluster_mode

  num_node_groups         = var.cluster_mode ? var.shard_count : null
  replicas_per_node_group = var.cluster_mode ? var.replicas_per_shard : null
  num_cache_clusters      = var.cluster_mode ? null : var.num_cache_clusters
}

locals {
  replication_group_id = aws_elasticache_replication_group.this.id
  metric_cache_cluster_ids = var.cluster_mode ? [
    for shard in range(var.shard_count) : format("%s-%04d-001", local.replication_group_id, shard + 1)
  ] : ["${local.replication_group_id}-001"]
}
