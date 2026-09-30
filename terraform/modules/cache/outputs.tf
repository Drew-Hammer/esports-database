output "endpoint" {
  value = var.cluster_mode ? aws_elasticache_replication_group.this.configuration_endpoint_address : aws_elasticache_replication_group.this.primary_endpoint_address
}

output "port" {
  value = aws_elasticache_replication_group.this.port
}

output "address" {
  value = "${var.cluster_mode ? aws_elasticache_replication_group.this.configuration_endpoint_address : aws_elasticache_replication_group.this.primary_endpoint_address}:${aws_elasticache_replication_group.this.port}"
}

output "cluster_mode" {
  value = var.cluster_mode
}

output "replication_group_id" {
  value = aws_elasticache_replication_group.this.id
}

output "metric_cache_cluster_ids" {
  value = local.metric_cache_cluster_ids
}
