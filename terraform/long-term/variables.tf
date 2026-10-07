variable "region" {
  type    = string
  default = "us-east-1"
}

variable "environment" {
  type    = string
  default = "long-term"
}

variable "name_prefix" {
  type    = string
  default = "esports-long"
}

variable "client_cidr" {
  type        = string
  description = "Your public IP as a /32. ProxySQL, SSH, and port 8080 open only to this CIDR."
}

variable "ssh_public_key" {
  type        = string
  default     = ""
  description = "Optional. Leave empty and use SSM Session Manager."
}

variable "alarm_email" {
  type    = string
  default = ""
}

variable "i_accept_long_term_cost" {
  type        = bool
  default     = false
  description = "Must be true to plan or apply. This stack is about $11-13 per hour until destroy."
}

variable "az_count" {
  type    = number
  default = 3
}

variable "writer_instance_class" {
  type    = string
  default = "db.r6g.4xlarge"
}

variable "replica_instance_class" {
  type    = string
  default = "db.r6g.2xlarge"
}

variable "replica_count" {
  type    = number
  default = 5
}

variable "allocated_storage" {
  type    = number
  default = 2000
}

variable "max_allocated_storage" {
  type    = number
  default = 4000
}

variable "storage_iops" {
  type    = number
  default = 12000
}

variable "storage_throughput" {
  type    = number
  default = 500
}

variable "max_connections" {
  type    = number
  default = 2000
}

variable "mysql_engine_version" {
  type    = string
  default = "8.0.43"
}

variable "proxy_instance_type" {
  type    = string
  default = "m6i.xlarge"
}

variable "proxy_max_connections" {
  type    = number
  default = 10000
}

variable "server_pool_connections" {
  type    = number
  default = 500
}

variable "proxy_threads" {
  type    = number
  default = 8
}

variable "cache_node_type" {
  type    = string
  default = "cache.r6g.xlarge"
}

variable "cache_cluster_mode" {
  type    = bool
  default = true
}

variable "cache_shards" {
  type    = number
  default = 3
}

variable "cache_replicas_per_shard" {
  type    = number
  default = 1
}

variable "cache_num_nodes" {
  type    = number
  default = 1
}

variable "cpu_alarm_percent" {
  type    = number
  default = 65
}

variable "replica_lag_seconds" {
  type    = number
  default = 1
}

variable "proxy_connection_alarm" {
  type    = number
  default = 9000
}

variable "cache_hit_rate_percent" {
  type    = number
  default = 80
}

variable "free_memory_bytes" {
  type    = number
  default = 8589934592
}

variable "write_iops_alarm" {
  type    = number
  default = 10800
}

variable "alarm_on_evictions" {
  type    = bool
  default = true
}
