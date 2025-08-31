# 📊 shuky.dev Metrics & Monitoring

Comprehensive CloudWatch dashboards and monitoring infrastructure for shuky.dev project.

## 🎯 Overview

This Terraform configuration creates production-ready monitoring dashboards for:

- **🔐 Authentication Service**: OAuth flows, session management, API performance
- **🚀 Application Performance**: CloudFront, S3, Route53, custom metrics
- **💰 Cost Monitoring**: Budget tracking, anomaly detection, optimization insights

## 🏗️ Architecture

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│   Auth Service  │    │   Application    │    │  Cost Monitor   │
│   Dashboard     │    │   Performance    │    │   Dashboard     │
│                 │    │   Dashboard      │    │                 │
├─────────────────┤    ├──────────────────┤    ├─────────────────┤
│ • Lambda Metrics│    │ • CloudFront     │    │ • Budget Alerts │
│ • API Gateway   │    │ • S3 Usage       │    │ • Service Costs │
│ • DynamoDB      │    │ • Route53 DNS    │    │ • Anomaly Det.  │
│ • OAuth Flows   │    │ • Custom Metrics │    │ • Optimization  │
└─────────────────┘    └──────────────────┘    └─────────────────┘
         │                       │                       │
         └───────────────────────┼───────────────────────┘
                                 │
                    ┌─────────────────────┐
                    │   SNS Alerts        │
                    │   Email/SMS         │
                    └─────────────────────┘
```

## 🚀 Quick Start

### 1. Configure Variables

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your settings
```

### 2. Deploy Dashboards

```bash
# Initialize Terraform
terraform init

# Plan deployment
terraform plan

# Deploy all dashboards
terraform apply
```

### 3. Access Dashboards

After deployment, use the output URLs to access your dashboards:

```bash
# View dashboard URLs
terraform output

# Open dashboards directly
open $(terraform output -raw auth_dashboard_url)
open $(terraform output -raw performance_dashboard_url)
open $(terraform output -raw cost_dashboard_url)
```

## 📈 Dashboard Features

### 🔐 Authentication Dashboard

**Real-time Monitoring:**
- Lambda function performance (invocations, duration, errors)
- API Gateway metrics (requests, latency, error rates)
- DynamoDB session storage (read/write capacity, item count)
- OAuth flow tracking and success rates

**Alerts:**
- Lambda errors > 5 in 5 minutes
- Lambda duration > 10 seconds
- API Gateway 5XX errors > 5
- DynamoDB throttling

### 🚀 Performance Dashboard

**Application Health:**
- CloudFront distribution metrics
- S3 website hosting performance
- DNS query volumes (Route53)
- Custom application metrics

**Custom Metrics:**
- Page views and user sessions
- Authentication attempts vs successes
- Application-specific KPIs

### 💰 Cost Dashboard

**Financial Monitoring:**
- Monthly cost breakdown by service
- Budget tracking with 80%/100% alerts
- Cost anomaly detection (>$5 variance)
- Usage metrics correlated to costs

**Optimization Insights:**
- Service-by-service cost analysis
- Efficiency recommendations
- Usage trend analysis

## 🔧 Configuration

### Environment Variables

```bash
# Required
export TF_VAR_alert_email="your-email@example.com"

# Optional
export TF_VAR_environment="production"  # or "staging"
export TF_VAR_monthly_budget_limit="10.00"
export TF_VAR_aws_region="us-east-1"
```

### Budget Configuration

Set appropriate budget limits:

- **Staging**: $5-10/month
- **Production**: $10-20/month

### Alert Configuration

Configure email alerts for:
- Cost budget exceeded (80% and 100%)
- Performance degradation
- Error rate increases
- Cost anomalies

## 📊 Metrics Collection

### Built-in AWS Metrics

Automatically collected from:
- AWS Lambda (invocations, duration, errors)
- API Gateway (requests, latency, errors)
- DynamoDB (capacity, throttles, sizes)
- S3 (storage, requests)
- CloudFront (requests, cache hit ratio)
- Route53 (query count)

### Custom Application Metrics

Generated from log patterns:
- `PageViews`: Website traffic
- `UserSessions`: Active user sessions
- `AuthenticationAttempts`: Login attempts
- `SuccessfulLogins`: Completed authentications

## 🚨 Alerting

### Cost Alerts

- **Budget Warning**: 80% of monthly budget
- **Budget Critical**: 100% of monthly budget  
- **Anomaly Detection**: Unusual cost patterns
- **Service Spikes**: Individual service cost increases

### Performance Alerts

- **High Error Rates**: >5% 4XX/5XX errors
- **Slow Response**: >10s Lambda duration
- **Low Traffic**: Unusual traffic drops
- **Service Unavailability**: Health check failures

### Operational Alerts

- **Lambda Errors**: Function execution errors
- **DynamoDB Throttling**: Capacity exceeded
- **Authentication Failures**: OAuth flow issues

## 🛠️ Maintenance

### Daily Tasks

- Review cost dashboard for unexpected charges
- Check performance metrics for anomalies
- Verify authentication success rates

### Weekly Tasks  

- Analyze budget trends
- Review alert history
- Optimize based on usage patterns

### Monthly Tasks

- Budget reconciliation
- Performance trend analysis
- Dashboard optimization

## 🔍 Troubleshooting

### Common Issues

**No Metrics Showing:**
```bash
# Check if resources exist
aws lambda list-functions --query 'Functions[?contains(FunctionName, `shuky`)]'
aws dynamodb list-tables --query 'TableNames[?contains(@, `shuky`)]'
```

**Missing Cost Data:**
```bash
# Enable billing alerts in AWS Console
# Billing > Billing preferences > Receive Billing Alerts
```

**Alert Not Working:**
```bash
# Check SNS subscription
aws sns list-subscriptions-by-topic --topic-arn $(terraform output -raw alerts_topic_arn)
```

## 📚 Resources

- [AWS CloudWatch Dashboards](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Dashboards.html)
- [Cost Management Best Practices](https://docs.aws.amazon.com/cost-management/latest/userguide/best-practices.html)
- [Lambda Monitoring](https://docs.aws.amazon.com/lambda/latest/dg/monitoring-functions.html)

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Update dashboards/metrics
4. Test with `terraform plan`
5. Submit pull request

## 📄 License

This project is part of the shuky.dev infrastructure suite.