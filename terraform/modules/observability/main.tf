resource "aws_sns_topic" "alarms" {
  name = "${var.name_prefix}-alarms"
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alarm_email == "" ? 0 : 1
  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

locals {
  alarm_actions = [aws_sns_topic.alarms.arn]
  hit_ids       = [for i in range(length(var.cache_cluster_ids)) : "h${i}"]
  evict_ids     = [for i in range(length(var.cache_cluster_ids)) : "e${i}"]
}

resource "aws_cloudwatch_metric_alarm" "writer_cpu" {
  alarm_name          = "${var.name_prefix}-writer-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 5
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 60
  statistic           = "Average"
  threshold           = var.cpu_alarm_percent
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = var.writer_identifier
  }
}

resource "aws_cloudwatch_metric_alarm" "free_memory" {
  alarm_name          = "${var.name_prefix}-writer-memory"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 5
  metric_name         = "FreeableMemory"
  namespace           = "AWS/RDS"
  period              = 60
  statistic           = "Average"
  threshold           = var.free_memory_bytes
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = var.writer_identifier
  }
}

resource "aws_cloudwatch_metric_alarm" "replica_lag" {
  for_each = toset(var.replica_identifiers)

  alarm_name          = "${var.name_prefix}-lag-${each.value}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 5
  metric_name         = "ReplicaLag"
  namespace           = "AWS/RDS"
  period              = 60
  statistic           = "Maximum"
  threshold           = var.replica_lag_seconds
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = each.value
  }
}

resource "aws_cloudwatch_metric_alarm" "proxy_connections" {
  alarm_name          = "${var.name_prefix}-proxy-connections"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 5
  metric_name         = "ClientConnections"
  namespace           = "Esports/ProxySQL"
  period              = 60
  statistic           = "Average"
  threshold           = var.proxy_connection_alarm
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = var.proxy_instance_id
  }
}

resource "aws_cloudwatch_metric_alarm" "cache_hit_rate" {
  alarm_name          = "${var.name_prefix}-cache-hit-rate"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 5
  threshold           = var.cache_hit_rate_percent
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
  treat_missing_data  = "notBreaching"

  dynamic "metric_query" {
    for_each = { for i, id in var.cache_cluster_ids : i => id }
    content {
      id = "h${metric_query.key}"
      metric {
        namespace   = "AWS/ElastiCache"
        metric_name = "CacheHitRate"
        period      = 60
        stat        = "Average"
        dimensions = {
          CacheClusterId = metric_query.value
        }
      }
    }
  }

  metric_query {
    id          = "hit"
    expression  = "MIN([${join(",", local.hit_ids)}])"
    label       = "Minimum cache hit rate"
    return_data = true
  }
}

resource "aws_cloudwatch_metric_alarm" "write_iops" {
  count = var.write_iops_alarm > 0 ? 1 : 0

  alarm_name          = "${var.name_prefix}-writer-iops"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 5
  metric_name         = "WriteIOPS"
  namespace           = "AWS/RDS"
  period              = 60
  statistic           = "Average"
  threshold           = var.write_iops_alarm
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = var.writer_identifier
  }
}

resource "aws_cloudwatch_metric_alarm" "evictions" {
  count = var.alarm_on_evictions ? 1 : 0

  alarm_name          = "${var.name_prefix}-cache-evictions"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 5
  threshold           = 0
  alarm_actions       = local.alarm_actions
  ok_actions          = local.alarm_actions
  treat_missing_data  = "notBreaching"

  dynamic "metric_query" {
    for_each = { for i, id in var.cache_cluster_ids : i => id }
    content {
      id = "e${metric_query.key}"
      metric {
        namespace   = "AWS/ElastiCache"
        metric_name = "Evictions"
        period      = 60
        stat        = "Sum"
        dimensions = {
          CacheClusterId = metric_query.value
        }
      }
    }
  }

  metric_query {
    id          = "evict"
    expression  = "SUM([${join(",", local.evict_ids)}])"
    label       = "Evicted keys"
    return_data = true
  }
}

resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = "${var.name_prefix}-esports"
  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        width  = 12
        height = 6
        properties = {
          title   = "Writer CPU"
          region  = var.region
          period  = 60
          stat    = "Average"
          metrics = [["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", var.writer_identifier]]
        }
      },
      {
        type   = "metric"
        width  = 12
        height = 6
        properties = {
          title   = "Replica lag"
          region  = var.region
          period  = 60
          stat    = "Maximum"
          metrics = [for id in var.replica_identifiers : ["AWS/RDS", "ReplicaLag", "DBInstanceIdentifier", id]]
        }
      },
      {
        type   = "metric"
        width  = 12
        height = 6
        properties = {
          title   = "Proxy client connections"
          region  = var.region
          period  = 60
          stat    = "Average"
          metrics = [["Esports/ProxySQL", "ClientConnections", "InstanceId", var.proxy_instance_id]]
        }
      }
    ]
  })
}
