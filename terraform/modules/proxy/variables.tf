variable "name_prefix" {
  type = string
}

variable "region" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "security_group_id" {
  type = string
}

variable "instance_type" {
  type = string
}

variable "ssh_public_key" {
  type    = string
  default = ""
}

variable "writer_address" {
  type = string
}

variable "replica_addresses" {
  type = list(string)
}

variable "master_username" {
  type = string
}

variable "master_password_parameter" {
  type = string
}

variable "app_password_parameter" {
  type = string
}

variable "monitor_password_parameter" {
  type = string
}

variable "master_password_parameter_arn" {
  type = string
}

variable "app_password_parameter_arn" {
  type = string
}

variable "monitor_password_parameter_arn" {
  type = string
}

variable "schema_sql_path" {
  type = string
}

variable "seed_sql_path" {
  type = string
}

variable "proxy_max_connections" {
  type = number
}

variable "server_pool_connections" {
  type = number
}

variable "proxy_threads" {
  type = number
}
