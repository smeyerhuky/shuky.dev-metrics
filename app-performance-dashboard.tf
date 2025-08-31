# Application Performance Dashboard
resource "aws_cloudwatch_dashboard" "app_performance" {
  dashboard_name = "${var.project_name}-performance-${var.environment}"

  dashboard_body = jsonencode({
    widgets = [
      # Application Performance Overview
      {
        type   = "text"
        x      = 0
        y      = 0
        width  = 24
        height = 1
        properties = {
          markdown = "# 🚀 Application Performance - ${title(var.environment)}"
        }
      },

      # CloudFront Distribution Metrics (if exists)
      {
        type   = "metric"
        x      = 0
        y      = 1
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/CloudFront", "Requests", "DistributionId", "ALL"],
            [".", "BytesDownloaded", ".", "ALL"],
            [".", "4xxErrorRate", ".", "ALL"],
            [".", "5xxErrorRate", ".", "ALL"]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "us-east-1"
          title   = "CloudFront Distribution"
          period  = 300
          stat    = "Sum"
        }
      },

      # S3 Website Hosting Metrics
      {
        type   = "metric"
        x      = 12
        y      = 1
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/S3", "BucketRequests", "BucketName", "shuky-dev-website-${var.environment}", "FilterId", "EntireBucket"],
            [".", "BucketSizeBytes", ".", ".", "StorageType", "StandardStorage"]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "S3 Website Hosting"
          period  = 300
          stat    = "Average"
        }
      },

      # Route53 DNS Query Metrics
      {
        type   = "metric"
        x      = 0
        y      = 7
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/Route53", "QueryCount", "HostedZoneId", "Z019008134DE3QE1ZJD88"]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "DNS Query Volume"
          period  = 300
          stat    = "Sum"
        }
      },

      # Application Health Check
      {
        type   = "metric"
        x      = 12
        y      = 7
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/Route53HealthCheckId", "HealthCheckStatus", "HealthCheckId", "ALL"],
            [".", "HealthCheckPercentHealthy", ".", "ALL"]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "Application Health Status"
          period  = 300
          stat    = "Average"
        }
      },

      # Custom Application Metrics
      {
        type   = "metric"
        x      = 0
        y      = 13
        width  = 24
        height = 6
        properties = {
          metrics = [
            ["Shuky/Application", "PageViews", "Environment", var.environment],
            [".", "UserSessions", ".", "."],
            [".", "AuthenticationAttempts", ".", "."],
            [".", "SuccessfulLogins", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "Custom Application Metrics"
          period  = 300
          stat    = "Sum"
        }
      }
    ]
  })
}

# Custom CloudWatch Metrics for Application Tracking
resource "aws_cloudwatch_log_metric_filter" "page_views" {
  name           = "shuky-page-views-${var.environment}"
  log_group_name = aws_cloudwatch_log_group.metrics_logs.name
  pattern        = "[timestamp, request_id, \"PAGE_VIEW\", path]"

  metric_transformation {
    name      = "PageViews"
    namespace = "Shuky/Application"
    value     = "1"
    default_value = "0"
    
    dimensions = {
      Environment = var.environment
    }
  }
}

resource "aws_cloudwatch_log_metric_filter" "user_sessions" {
  name           = "shuky-user-sessions-${var.environment}"
  log_group_name = "/aws/lambda/${data.aws_lambda_function.auth_service.function_name}"
  pattern        = "[timestamp, request_id, \"INFO\", \"Session created\"]"

  metric_transformation {
    name      = "UserSessions"
    namespace = "Shuky/Application"
    value     = "1"
    default_value = "0"
    
    dimensions = {
      Environment = var.environment
    }
  }
}

resource "aws_cloudwatch_log_metric_filter" "auth_attempts" {
  name           = "shuky-auth-attempts-${var.environment}"
  log_group_name = "/aws/lambda/${data.aws_lambda_function.auth_service.function_name}"
  pattern        = "[timestamp, request_id, \"INFO\", \"Auth request:\"]"

  metric_transformation {
    name      = "AuthenticationAttempts"
    namespace = "Shuky/Application"
    value     = "1"
    default_value = "0"
    
    dimensions = {
      Environment = var.environment
    }
  }
}

resource "aws_cloudwatch_log_metric_filter" "successful_logins" {
  name           = "shuky-successful-logins-${var.environment}"
  log_group_name = "/aws/lambda/${data.aws_lambda_function.auth_service.function_name}"
  pattern        = "[timestamp, request_id, \"INFO\", \"GitHub callback\", \"success\"]"

  metric_transformation {
    name      = "SuccessfulLogins"
    namespace = "Shuky/Application"
    value     = "1"
    default_value = "0"
    
    dimensions = {
      Environment = var.environment
    }
  }
}

# Performance Alarms
resource "aws_cloudwatch_metric_alarm" "high_error_rate" {
  alarm_name          = "${var.project_name}-high-error-rate-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "4xxErrorRate"
  namespace           = "AWS/CloudFront"
  period              = "300"
  statistic           = "Average"
  threshold           = "5"
  alarm_description   = "High 4XX error rate detected"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  tags = {
    Name = "high-error-rate"
  }
}

resource "aws_cloudwatch_metric_alarm" "low_page_views" {
  alarm_name          = "${var.project_name}-low-traffic-${var.environment}"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "3"
  metric_name         = "PageViews"
  namespace           = "Shuky/Application"
  period              = "3600"  # 1 hour
  statistic           = "Sum"
  threshold           = "1"
  alarm_description   = "Unusually low traffic detected"
  treat_missing_data  = "breaching"
  
  dimensions = {
    Environment = var.environment
  }

  tags = {
    Name = "low-traffic"
  }
}