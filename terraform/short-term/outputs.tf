output "proxy_public_ip" {
  value = module.proxy.public_ip
}

output "writer_address" {
  value = module.mysql.writer_address
}

output "replica_addresses" {
  value = module.mysql.replica_addresses
}

output "cache_address" {
  value = module.cache.address
}

output "cache_cluster_mode" {
  value = module.cache.cluster_mode
}

output "app_username" {
  value = module.mysql.app_username
}

output "master_username" {
  value = module.mysql.master_username
}

output "app_password_parameter" {
  value = module.mysql.app_password_parameter
}

output "master_password_parameter" {
  value = module.mysql.master_password_parameter
}

output "proxy_admin_password_parameter" {
  value = module.proxy.admin_password_parameter
}

output "dashboard_name" {
  value = module.observability.dashboard_name
}
