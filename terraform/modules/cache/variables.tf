variable "name_prefix" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "security_group_id" {
  type = string
}

variable "node_type" {
  type = string
}

variable "cluster_mode" {
  type = bool
}

variable "shard_count" {
  type = number
}

variable "replicas_per_shard" {
  type = number
}

variable "num_cache_clusters" {
  type = number
}
