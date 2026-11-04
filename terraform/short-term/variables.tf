variable "region" {
  type    = string
  default = "us-east-1"
}

variable "environment" {
  type    = string
  default = "short-term"
}

variable "name_prefix" {
  type    = string
  default = "esports-short"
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

variable "az_count" {
  type    = number
  default = 2
}

variable "writer_instance_class" {
  type    = string
  default = "db.r6g.xlarge"
}

variable "replica_instance_class" {
  type    = string
  default = "db.r6g.xlarge"
}

variable "replica_count" {
  type    = number
  default = 2
}

variable "allocated_storage" {
  type    = number
  default = 500
}

variable "max_allocated_storage" {
  type    = number
  default = 1000
}

variable "storage_iops" {
  type        = number
  default     = 12000
  description = "gp3 baseline at 400 GiB and above. 3000 is valid only below 400 GiB."
}

variable "storage_throughput" {
  type        = number
  default     = 500
  description = "gp3 baseline MiB/s at 400 GiB and above."
}

variable "max_connections" {
  type    = number
  default = 500
}

variable "mysql_engine_version" {
  type    = string
  default = "8.0.43"
}

variable "proxy_instance_type" {
  type    = string
  default = "m6i.large"
}

variable "proxy_max_connections" {
  type    = number
  default = 1000
}

variable "server_pool_connections" {
  type    = number
  default = 200
}

variable "proxy_threads" {
  type    = number
  default = 4
}

variable "cache_node_type" {
  type    = string
  default = "cache.r6g.large"
}

variable "cache_cluster_mode" {
  type    = bool
  default = false
}

variable "cache_shards" {
  type    = number
  default = 1
}

variable "cache_replicas_per_shard" {
  type    = number
  default = 0
}

variable "cache_num_nodes" {
  type    = number
  default = 1
}

variable "cpu_alarm_percent" {
  type    = number
  default = 70
}

variable "replica_lag_seconds" {
  type    = number
  default = 2
}

variable "proxy_connection_alarm" {
  type    = number
  default = 900
}

variable "cache_hit_rate_percent" {
  type    = number
  default = 70
}

variable "free_memory_bytes" {
  type    = number
  default = 2147483648
}

variable "write_iops_alarm" {
  type    = number
  default = 0
}

variable "alarm_on_evictions" {
  type    = bool
  default = false
}
