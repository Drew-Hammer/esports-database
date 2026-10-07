output "writer_address" {
  value = aws_db_instance.primary.address
}

output "writer_identifier" {
  value = aws_db_instance.primary.identifier
}

output "replica_addresses" {
  value = aws_db_instance.replica[*].address
}

output "replica_identifiers" {
  value = aws_db_instance.replica[*].identifier
}

output "master_username" {
  value = aws_db_instance.primary.username
}

output "app_username" {
  value = "esports"
}

output "master_password_parameter" {
  value = aws_ssm_parameter.master_password.name
}

output "app_password_parameter" {
  value = aws_ssm_parameter.app_password.name
}

output "monitor_password_parameter" {
  value = aws_ssm_parameter.monitor_password.name
}

output "master_password_parameter_arn" {
  value = aws_ssm_parameter.master_password.arn
}

output "app_password_parameter_arn" {
  value = aws_ssm_parameter.app_password.arn
}

output "monitor_password_parameter_arn" {
  value = aws_ssm_parameter.monitor_password.arn
}
