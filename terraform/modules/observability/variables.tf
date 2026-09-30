variable "name_prefix" {
  type = string
}

variable "region" {
  type = string
}

variable "writer_identifier" {
  type = string
}

variable "replica_identifiers" {
  type = list(string)
}

variable "proxy_instance_id" {
  type = string
}

variable "cache_cluster_ids" {
  type = list(string)
}

variable "cpu_alarm_percent" {
  type = number
}

variable "replica_lag_seconds" {
  type = number
}

variable "proxy_connection_alarm" {
  type = number
}

variable "cache_hit_rate_percent" {
  type = number
}

variable "free_memory_bytes" {
  type = number
}

variable "write_iops_alarm" {
  type    = number
  default = 0
}

variable "alarm_on_evictions" {
  type    = bool
  default = false
}

variable "alarm_email" {
  type    = string
  default = ""
}
