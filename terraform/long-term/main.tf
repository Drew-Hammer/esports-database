resource "terraform_data" "cost_gate" {
  input = var.i_accept_long_term_cost

  lifecycle {
    precondition {
      condition     = var.i_accept_long_term_cost
      error_message = "Long-term is about $11-13 per hour while it exists. Set i_accept_long_term_cost = true to plan or apply, and run terraform destroy when the run is done."
    }
  }
}

module "network" {
  source      = "../modules/network"
  name_prefix = var.name_prefix
  az_count    = var.az_count
  client_cidr = var.client_cidr
}

module "mysql" {
  source                 = "../modules/mysql"
  name_prefix            = var.name_prefix
  subnet_ids             = module.network.private_subnet_ids
  security_group_id      = module.network.mysql_security_group_id
  writer_instance_class  = var.writer_instance_class
  replica_instance_class = var.replica_instance_class
  replica_count          = var.replica_count
  allocated_storage      = var.allocated_storage
  max_allocated_storage  = var.max_allocated_storage
  storage_iops           = var.storage_iops
  storage_throughput     = var.storage_throughput
  max_connections        = var.max_connections
  engine_version         = var.mysql_engine_version
}

module "cache" {
  source             = "../modules/cache"
  name_prefix        = var.name_prefix
  subnet_ids         = module.network.private_subnet_ids
  security_group_id  = module.network.cache_security_group_id
  node_type          = var.cache_node_type
  cluster_mode       = var.cache_cluster_mode
  shard_count        = var.cache_shards
  replicas_per_shard = var.cache_replicas_per_shard
  num_cache_clusters = var.cache_num_nodes
}

module "proxy" {
  source                         = "../modules/proxy"
  name_prefix                    = var.name_prefix
  region                         = var.region
  subnet_id                      = module.network.public_subnet_ids[0]
  security_group_id              = module.network.proxy_security_group_id
  instance_type                  = var.proxy_instance_type
  ssh_public_key                 = var.ssh_public_key
  writer_address                 = module.mysql.writer_address
  replica_addresses              = module.mysql.replica_addresses
  master_username                = module.mysql.master_username
  master_password_parameter      = module.mysql.master_password_parameter
  app_password_parameter         = module.mysql.app_password_parameter
  monitor_password_parameter     = module.mysql.monitor_password_parameter
  master_password_parameter_arn  = module.mysql.master_password_parameter_arn
  app_password_parameter_arn     = module.mysql.app_password_parameter_arn
  monitor_password_parameter_arn = module.mysql.monitor_password_parameter_arn
  schema_sql_path                = abspath("${path.module}/../../sql/esports_schema.sql")
  seed_sql_path                  = abspath("${path.module}/../../sql/seed.sql")
  proxy_max_connections          = var.proxy_max_connections
  server_pool_connections        = var.server_pool_connections
  proxy_threads                  = var.proxy_threads
}

module "observability" {
  source                 = "../modules/observability"
  name_prefix            = var.name_prefix
  region                 = var.region
  writer_identifier      = module.mysql.writer_identifier
  replica_identifiers    = module.mysql.replica_identifiers
  proxy_instance_id      = module.proxy.instance_id
  cache_cluster_ids      = module.cache.metric_cache_cluster_ids
  cpu_alarm_percent      = var.cpu_alarm_percent
  replica_lag_seconds    = var.replica_lag_seconds
  proxy_connection_alarm = var.proxy_connection_alarm
  cache_hit_rate_percent = var.cache_hit_rate_percent
  free_memory_bytes      = var.free_memory_bytes
  write_iops_alarm       = var.write_iops_alarm
  alarm_on_evictions     = var.alarm_on_evictions
  alarm_email            = var.alarm_email
}
