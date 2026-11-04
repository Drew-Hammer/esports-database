resource "random_password" "master" {
  length  = 24
  special = false
}

resource "random_password" "app" {
  length  = 24
  special = false
}

resource "random_password" "monitor" {
  length  = 24
  special = false
}

resource "aws_ssm_parameter" "master_password" {
  name  = "/${var.name_prefix}/db/master_password"
  type  = "SecureString"
  value = random_password.master.result
}

resource "aws_ssm_parameter" "app_password" {
  name  = "/${var.name_prefix}/db/app_password"
  type  = "SecureString"
  value = random_password.app.result
}

resource "aws_ssm_parameter" "monitor_password" {
  name  = "/${var.name_prefix}/db/monitor_password"
  type  = "SecureString"
  value = random_password.monitor.result
}

resource "aws_db_subnet_group" "this" {
  name       = "${var.name_prefix}-mysql"
  subnet_ids = var.subnet_ids
}

resource "aws_db_parameter_group" "this" {
  name   = "${var.name_prefix}-mysql80"
  family = "mysql8.0"

  parameter {
    name         = "innodb_buffer_pool_size"
    value        = "{DBInstanceClassMemory*3/4}"
    apply_method = "pending-reboot"
  }

  parameter {
    name  = "max_connections"
    value = tostring(var.max_connections)
  }

  parameter {
    name         = "sync_binlog"
    value        = "1"
    apply_method = "pending-reboot"
  }

  parameter {
    name  = "innodb_flush_log_at_trx_commit"
    value = "1"
  }

  parameter {
    name         = "character_set_server"
    value        = "utf8mb4"
    apply_method = "pending-reboot"
  }

  parameter {
    name         = "collation_server"
    value        = "utf8mb4_0900_ai_ci"
    apply_method = "pending-reboot"
  }
}

resource "aws_db_instance" "primary" {
  identifier                 = "${var.name_prefix}-writer"
  engine                     = "mysql"
  engine_version             = var.engine_version
  instance_class             = var.writer_instance_class
  db_name                    = "esports_db"
  username                   = "esports_admin"
  password                   = random_password.master.result
  allocated_storage          = var.allocated_storage
  max_allocated_storage      = var.max_allocated_storage
  storage_type               = "gp3"
  iops                       = var.storage_iops
  storage_throughput         = var.storage_throughput
  storage_encrypted          = true
  multi_az                   = true
  publicly_accessible        = false
  db_subnet_group_name       = aws_db_subnet_group.this.name
  vpc_security_group_ids     = [var.security_group_id]
  parameter_group_name       = aws_db_parameter_group.this.name
  backup_retention_period    = var.backup_retention_days
  auto_minor_version_upgrade = true
  apply_immediately          = true
  deletion_protection        = false
  skip_final_snapshot        = true
  copy_tags_to_snapshot      = true

  timeouts {
    create = "90m"
  }
}

resource "aws_db_instance" "replica" {
  count = var.replica_count

  identifier             = "${var.name_prefix}-replica-${count.index + 1}"
  replicate_source_db    = aws_db_instance.primary.identifier
  instance_class         = var.replica_instance_class
  publicly_accessible    = false
  storage_encrypted      = true
  skip_final_snapshot    = true
  max_allocated_storage  = var.max_allocated_storage
  vpc_security_group_ids = [var.security_group_id]
  parameter_group_name   = aws_db_parameter_group.this.name
  apply_immediately      = true

  timeouts {
    create = "90m"
  }
}
