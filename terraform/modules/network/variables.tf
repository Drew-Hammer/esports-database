variable "name_prefix" {
  type = string
}

variable "az_count" {
  type = number
}

variable "client_cidr" {
  type        = string
  description = "CIDR allowed to reach ProxySQL, SSH, and the harness port. Use a /32."
}
