# Cost Monitoring Dashboard
resource "aws_cloudwatch_dashboard" "cost_monitoring" {
  dashboard_name = "${var.project_name}-costs-${var.environment}"

  dashboard_body = jsonencode({
    widgets = [
      # Cost Overview Header
      {
        type   = "text"
        x      = 0
        y      = 0
        width  = 24
        height = 1
        properties = {
          markdown = "# 💰 Cost Monitoring - ${title(var.environment)}"
        }
      },

      # Monthly Cost Trend
      {
        type   = "metric"
        x      = 0
        y      = 1
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/Billing", "EstimatedCharges", "Currency", "USD"],
            [".", ".", "ServiceName", "AmazonS3", "Currency", "USD"],
            [".", ".", "ServiceName", "AmazonCloudFront", "Currency", "USD"],
            [".", ".", "ServiceName", "AmazonRoute53", "Currency", "USD"],
            [".", ".", "ServiceName", "AWSLambda", "Currency", "USD"],
            [".", ".", "ServiceName", "AmazonDynamoDB", "Currency", "USD"]
          ]
          view    = "timeSeries"
          stacked = false
          region  = "us-east-1"
          title   = "Monthly Cost Breakdown"
          period  = 86400  # Daily
          stat    = "Maximum"
        }
      },

      # Cost by Service
      {
        type   = "metric"
        x      = 12
        y      = 1
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/Billing", "EstimatedCharges", "ServiceName", "AmazonS3", "Currency", "USD"],
            [".", ".", "ServiceName", "AmazonCloudFront", "Currency", "USD"],
            [".", ".", "ServiceName", "AWSLambda", "Currency", "USD"],
            [".", ".", "ServiceName", "AmazonDynamoDB", "Currency", "USD"],
            [".", ".", "ServiceName", "AmazonRoute53", "Currency", "USD"],
            [".", ".", "ServiceName", "AWSSecretsManager", "Currency", "USD"]
          ]
          view    = "pie"
          region  = "us-east-1"
          title   = "Cost Distribution by Service"
          period  = 86400
          stat    = "Maximum"
        }
      },

      # Usage Metrics for Cost Analysis
      {
        type   = "metric"
        x      = 0
        y      = 7
        width  = 8
        height = 6
        properties = {
          metrics = [
            ["AWS/Lambda", "Invocations", "FunctionName", data.aws_lambda_function.auth_service.function_name],
            [".", "Duration", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "Lambda Usage (Cost Driver)"
          period  = 3600
          stat    = "Sum"
        }
      },

      # DynamoDB Usage
      {
        type   = "metric"
        x      = 8
        y      = 7
        width  = 8
        height = 6
        properties = {
          metrics = [
            ["AWS/DynamoDB", "ConsumedReadCapacityUnits", "TableName", data.aws_dynamodb_table.sessions.name],
            [".", "ConsumedWriteCapacityUnits", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "DynamoDB Consumption"
          period  = 3600
          stat    = "Sum"
        }
      },

      # S3 Storage Usage
      {
        type   = "metric"
        x      = 16
        y      = 7
        width  = 8
        height = 6
        properties = {
          metrics = [
            ["AWS/S3", "BucketSizeBytes", "BucketName", "shuky-dev-website-${var.environment}", "StorageType", "StandardStorage"],
            [".", "NumberOfObjects", ".", ".", ".", "AllStorageTypes"]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "S3 Storage Usage"
          period  = 86400
          stat    = "Average"
        }
      },

      # Cost Optimization Recommendations
      {
        type   = "text"
        x      = 0
        y      = 13
        width  = 24
        height = 4
        properties = {
          markdown = "## 💡 Cost Optimization Tips\n\n**Current Infrastructure Efficiency:**\n- **Lambda**: Pay-per-invocation model ✅\n- **DynamoDB**: On-demand billing ✅  \n- **S3**: Lifecycle policies recommended 📋\n- **CloudFront**: Edge caching optimized ✅\n\n**Monthly Targets:**\n- Total: ~$2-5 for staging/production\n- Lambda: <$0.50/month\n- DynamoDB: <$1/month\n- S3: <$1/month\n- Route53: $0.50/hosted zone"
        }
      }
    ]
  })
}

# Cost Budget and Alerts
resource "aws_budgets_budget" "shuky_dev_budget" {
  name         = "${var.project_name}-monthly-budget-${var.environment}"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_limit
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  cost_filters = {
    TagKey = ["Project"]
    TagValue = ["shuky-dev"]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                 = 80
    threshold_type            = "PERCENTAGE"
    notification_type         = "ACTUAL"
    subscriber_email_addresses = var.alert_email != "" ? [var.alert_email] : []
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                 = 100
    threshold_type            = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = var.alert_email != "" ? [var.alert_email] : []
  }
}

variable "monthly_budget_limit" {
  description = "Monthly budget limit in USD"
  type        = string
  default     = "10.00"
}

# Cost Anomaly Detection
resource "aws_ce_anomaly_detector" "shuky_dev_anomaly" {
  name      = "${var.project_name}-anomaly-detector"
  frequency = "DAILY"
  monitor_type = "DIMENSIONAL"

  specification = jsonencode({
    Dimension = "SERVICE"
    MatchOptions = ["EQUALS"]
    Values = ["Amazon Simple Storage Service", "AWS Lambda", "Amazon DynamoDB", "Amazon CloudFront"]
  })

  tags = {
    Name = "shuky-dev-cost-anomaly-detector"
  }
}

resource "aws_ce_anomaly_subscription" "shuky_dev_anomaly_subscription" {
  name      = "${var.project_name}-anomaly-subscription"
  frequency = "DAILY"
  
  anomaly_detector {
    anomaly_detector_arn = aws_ce_anomaly_detector.shuky_dev_anomaly.arn
  }

  subscriber {
    type    = "EMAIL"
    address = var.alert_email
  }

  threshold_expression {
    and {
      dimension {
        key           = "ANOMALY_TOTAL_IMPACT_ABSOLUTE"
        values        = ["5"]  # Alert if anomaly impact > $5
        match_options = ["GREATER_THAN_OR_EQUAL"]
      }
    }
  }

  depends_on = [aws_ce_anomaly_detector.shuky_dev_anomaly]
}

# Cost Optimization Alarms
resource "aws_cloudwatch_metric_alarm" "monthly_cost_alarm" {
  count               = var.alert_email != "" ? 1 : 0
  alarm_name          = "${var.project_name}-monthly-cost-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "EstimatedCharges"
  namespace           = "AWS/Billing"
  period              = "86400"
  statistic           = "Maximum"
  threshold           = var.monthly_budget_limit
  alarm_description   = "Monthly AWS costs exceeded budget"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    Currency = "USD"
  }

  tags = {
    Name = "monthly-cost-alarm"
  }
}