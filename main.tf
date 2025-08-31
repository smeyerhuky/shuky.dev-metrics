terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "shuky-dev"
      Environment = var.environment
      ManagedBy   = "terraform"
      Repository  = "shuky.dev-metrics"
      Owner       = "shuky"
      Purpose     = "monitoring-dashboards"
    }
  }
}

# Variables
variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment (staging/production)"
  type        = string
  default     = "production"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "shuky-dev"
}

# Data sources to reference existing infrastructure
data "aws_caller_identity" "current" {}

data "aws_lambda_function" "auth_service" {
  function_name = var.environment == "staging" ? "shuky-auth-service-staging" : "shuky-auth-service-production"
}

data "aws_dynamodb_table" "sessions" {
  name = var.environment == "staging" ? "shuky-sessions-staging" : "shuky-sessions-production"
}

data "aws_api_gateway_rest_api" "auth_api" {
  name = "shuky-auth-api"
}

# CloudWatch Log Groups for centralized logging
resource "aws_cloudwatch_log_group" "metrics_logs" {
  name              = "/aws/shuky-dev/metrics"
  retention_in_days = 30

  tags = {
    Name = "shuky-dev-metrics-logs"
  }
}

# SNS Topic for alerts
resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-alerts-${var.environment}"

  tags = {
    Name = "shuky-dev-alerts"
  }
}

# SNS Topic subscription (add your email)
resource "aws_sns_topic_subscription" "email_alerts" {
  count     = var.alert_email != "" ? 1 : 0
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

variable "alert_email" {
  description = "Email address for alerts"
  type        = string
  default     = ""
}