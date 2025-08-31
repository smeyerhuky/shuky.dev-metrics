# Dashboard URLs
output "auth_dashboard_url" {
  description = "URL to the authentication service dashboard"
  value       = "https://console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards:name=${aws_cloudwatch_dashboard.auth_service.dashboard_name}"
}

output "performance_dashboard_url" {
  description = "URL to the application performance dashboard"
  value       = "https://console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards:name=${aws_cloudwatch_dashboard.app_performance.dashboard_name}"
}

output "cost_dashboard_url" {
  description = "URL to the cost monitoring dashboard"
  value       = "https://console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards:name=${aws_cloudwatch_dashboard.cost_monitoring.dashboard_name}"
}

# SNS Topic for Alerts
output "alerts_topic_arn" {
  description = "ARN of the SNS topic for alerts"
  value       = aws_sns_topic.alerts.arn
}

# Budget Information
output "budget_name" {
  description = "Name of the AWS budget"
  value       = aws_budgets_budget.shuky_dev_budget.name
}

output "monthly_budget_limit" {
  description = "Monthly budget limit"
  value       = "${var.monthly_budget_limit} USD"
}

# Anomaly Detection
output "anomaly_detector_arn" {
  description = "ARN of the cost anomaly detector"
  value       = aws_ce_anomaly_detector.shuky_dev_anomaly.arn
}

# Quick Access Commands
output "dashboard_commands" {
  description = "Quick commands to access dashboards"
  value = {
    auth_dashboard = "aws cloudwatch get-dashboard --dashboard-name ${aws_cloudwatch_dashboard.auth_service.dashboard_name}"
    performance_dashboard = "aws cloudwatch get-dashboard --dashboard-name ${aws_cloudwatch_dashboard.app_performance.dashboard_name}"
    cost_dashboard = "aws cloudwatch get-dashboard --dashboard-name ${aws_cloudwatch_dashboard.cost_monitoring.dashboard_name}"
    list_alarms = "aws cloudwatch describe-alarms --alarm-name-prefix ${var.project_name}"
  }
}