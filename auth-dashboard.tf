# Authentication Service Dashboard
resource "aws_cloudwatch_dashboard" "auth_service" {
  dashboard_name = "${var.project_name}-auth-${var.environment}"

  dashboard_body = jsonencode({
    widgets = [
      # Authentication Overview Row
      {
        type   = "text"
        x      = 0
        y      = 0
        width  = 24
        height = 1
        properties = {
          markdown = "# 🔐 Authentication Service - ${title(var.environment)}"
        }
      },

      # Lambda Function Metrics
      {
        type   = "metric"
        x      = 0
        y      = 1
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/Lambda", "Invocations", "FunctionName", data.aws_lambda_function.auth_service.function_name],
            [".", "Duration", ".", "."],
            [".", "Errors", ".", "."],
            [".", "Throttles", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "Lambda Function Performance"
          period  = 300
          stat    = "Sum"
        }
      },

      # API Gateway Metrics
      {
        type   = "metric"
        x      = 12
        y      = 1
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/ApiGateway", "Count", "ApiName", "shuky-auth-api"],
            [".", "Latency", ".", "."],
            [".", "4XXError", ".", "."],
            [".", "5XXError", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "API Gateway Performance"
          period  = 300
          stat    = "Sum"
        }
      },

      # DynamoDB Metrics
      {
        type   = "metric"
        x      = 0
        y      = 7
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/DynamoDB", "ConsumedReadCapacityUnits", "TableName", data.aws_dynamodb_table.sessions.name],
            [".", "ConsumedWriteCapacityUnits", ".", "."],
            [".", "ItemCount", ".", "."],
            [".", "TableSizeBytes", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "Session Storage (DynamoDB)"
          period  = 300
          stat    = "Average"
        }
      },

      # Authentication Success Rate
      {
        type   = "log"
        x      = 12
        y      = 7
        width  = 12
        height = 6
        properties = {
          query   = "SOURCE '/aws/lambda/${data.aws_lambda_function.auth_service.function_name}'\n| fields @timestamp, @message\n| filter @message like /OAuth/\n| stats count() by bin(5m)"
          region  = var.aws_region
          title   = "OAuth Events (5min intervals)"
          view    = "table"
        }
      },

      # Recent Authentication Logs
      {
        type   = "log"
        x      = 0
        y      = 13
        width  = 24
        height = 8
        properties = {
          query   = "SOURCE '/aws/lambda/${data.aws_lambda_function.auth_service.function_name}'\n| fields @timestamp, @message\n| filter @message like /Auth request/ or @message like /GitHub callback/ or @message like /Session/\n| sort @timestamp desc\n| limit 100"
          region  = var.aws_region
          title   = "Recent Authentication Activity"
          view    = "table"
        }
      }
    ]
  })
}

# Authentication Alarms
resource "aws_cloudwatch_metric_alarm" "auth_lambda_errors" {
  alarm_name          = "${var.project_name}-auth-lambda-errors-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = "300"
  statistic           = "Sum"
  threshold           = "5"
  alarm_description   = "This metric monitors lambda errors"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    FunctionName = data.aws_lambda_function.auth_service.function_name
  }

  tags = {
    Name = "auth-lambda-errors"
  }
}

resource "aws_cloudwatch_metric_alarm" "auth_lambda_duration" {
  alarm_name          = "${var.project_name}-auth-lambda-duration-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "Duration"
  namespace           = "AWS/Lambda"
  period              = "300"
  statistic           = "Average"
  threshold           = "10000"  # 10 seconds
  alarm_description   = "Lambda function duration is too high"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    FunctionName = data.aws_lambda_function.auth_service.function_name
  }

  tags = {
    Name = "auth-lambda-duration"
  }
}

resource "aws_cloudwatch_metric_alarm" "api_gateway_5xx" {
  alarm_name          = "${var.project_name}-api-gateway-5xx-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "5XXError"
  namespace           = "AWS/ApiGateway"
  period              = "300"
  statistic           = "Sum"
  threshold           = "5"
  alarm_description   = "API Gateway 5XX errors"
  alarm_actions       = [aws_sns_topic.alerts.arn]

  dimensions = {
    ApiName = "shuky-auth-api"
  }

  tags = {
    Name = "api-gateway-5xx-errors"
  }
}