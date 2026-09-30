data "aws_caller_identity" "current" {}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "random_password" "admin" {
  length  = 24
  special = false
}

resource "aws_ssm_parameter" "admin_password" {
  name  = "/${var.name_prefix}/proxy/admin_password"
  type  = "SecureString"
  value = random_password.admin.result
}

resource "aws_s3_bucket" "schema" {
  bucket        = "${var.name_prefix}-schema-${data.aws_caller_identity.current.account_id}"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "schema" {
  bucket                  = aws_s3_bucket.schema.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_object" "schema" {
  bucket = aws_s3_bucket.schema.id
  key    = "sql/esports_schema.sql"
  source = var.schema_sql_path
  etag   = filemd5(var.schema_sql_path)
}

resource "aws_s3_object" "seed" {
  bucket = aws_s3_bucket.schema.id
  key    = "sql/seed.sql"
  source = var.seed_sql_path
  etag   = filemd5(var.seed_sql_path)
}

resource "aws_key_pair" "this" {
  count      = var.ssh_public_key == "" ? 0 : 1
  key_name   = "${var.name_prefix}-proxy"
  public_key = var.ssh_public_key
}

resource "aws_iam_role" "proxy" {
  name = "${var.name_prefix}-proxy"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.proxy.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "proxy" {
  name = "${var.name_prefix}-proxy"
  role = aws_iam_role.proxy.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["s3:GetObject"]
        Resource = [
          "${aws_s3_bucket.schema.arn}/${aws_s3_object.schema.key}",
          "${aws_s3_bucket.schema.arn}/${aws_s3_object.seed.key}",
        ]
      },
      {
        Effect = "Allow"
        Action = ["ssm:GetParameter"]
        Resource = [
          var.master_password_parameter_arn,
          var.app_password_parameter_arn,
          var.monitor_password_parameter_arn,
          aws_ssm_parameter.admin_password.arn,
        ]
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ssm.${var.region}.amazonaws.com"
          }
        }
      },
      {
        Effect   = "Allow"
        Action   = ["cloudwatch:PutMetricData"]
        Resource = "*"
      },
    ]
  })
}

resource "aws_iam_instance_profile" "proxy" {
  name = "${var.name_prefix}-proxy"
  role = aws_iam_role.proxy.name
}

locals {
  servers = concat(
    [{ address = var.writer_address, hostgroup = 10, comment = "writer" }],
    [for i, addr in var.replica_addresses : { address = addr, hostgroup = 20, comment = "reader-${i + 1}" }],
  )
}

resource "aws_instance" "proxy" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [var.security_group_id]
  iam_instance_profile   = aws_iam_instance_profile.proxy.name
  key_name               = var.ssh_public_key == "" ? null : aws_key_pair.this[0].key_name
  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    region                  = var.region
    writer_address          = var.writer_address
    schema_bucket           = aws_s3_bucket.schema.id
    schema_key              = aws_s3_object.schema.key
    seed_key                = aws_s3_object.seed.key
    ssm_master              = var.master_password_parameter
    ssm_app                 = var.app_password_parameter
    ssm_monitor             = var.monitor_password_parameter
    ssm_admin               = aws_ssm_parameter.admin_password.name
    master_username         = var.master_username
    proxy_max_connections   = var.proxy_max_connections
    server_pool_connections = var.server_pool_connections
    proxy_threads           = var.proxy_threads
    servers                 = local.servers
  })

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  depends_on = [aws_s3_object.schema, aws_s3_object.seed]
}

resource "aws_eip" "proxy" {
  domain   = "vpc"
  instance = aws_instance.proxy.id
}
