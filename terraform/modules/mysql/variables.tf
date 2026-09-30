variable "name_prefix" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "security_group_id" {
  type = string
}

variable "writer_instance_class" {
  type = string
}

variable "replica_instance_class" {
  type = string
}

variable "replica_count" {
  type = number
}

variable "allocated_storage" {
  type = number
}

variable "max_allocated_storage" {
  type = number
}

variable "storage_iops" {
  type = number
}

variable "storage_throughput" {
  type = number
}

variable "max_connections" {
  type = number
}

variable "backup_retention_days" {
  type    = number
  default = 7
}

variable "engine_version" {
  type    = string
  default = "8.0.43"
}
