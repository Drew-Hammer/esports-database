output "public_ip" {
  value = aws_eip.proxy.public_ip
}

output "instance_id" {
  value = aws_instance.proxy.id
}

output "admin_password_parameter" {
  value = aws_ssm_parameter.admin_password.name
}
