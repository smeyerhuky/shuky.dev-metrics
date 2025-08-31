#!/bin/bash

# 📊 Dashboard Deployment Script for shuky.dev-metrics
# Deploys comprehensive monitoring infrastructure

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}📊 Deploying shuky.dev Monitoring Dashboards${NC}"
echo "================================================="

# Check prerequisites
echo -e "\n${YELLOW}🔍 Checking Prerequisites...${NC}"

# Check if terraform is installed
if ! command -v terraform &> /dev/null; then
    echo -e "${RED}❌ Terraform not found. Please install Terraform.${NC}"
    exit 1
fi

# Check if AWS CLI is installed  
if ! command -v aws &> /dev/null; then
    echo -e "${RED}❌ AWS CLI not found. Please install AWS CLI.${NC}"
    exit 1
fi

# Check AWS credentials
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}❌ AWS credentials not configured. Run 'aws configure' or 'aws sso login'.${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Prerequisites satisfied${NC}"

# Get current AWS account info
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION=$(aws configure get region || echo "us-east-1")
echo -e "${BLUE}📋 AWS Account: $ACCOUNT_ID${NC}"
echo -e "${BLUE}📍 Region: $REGION${NC}"

# Environment selection
echo -e "\n${YELLOW}🎯 Select Environment:${NC}"
echo "1) Production"  
echo "2) Staging"
echo "3) Both"
read -p "Choose (1-3): " env_choice

case $env_choice in
    1)
        ENVIRONMENTS=("production")
        ;;
    2)
        ENVIRONMENTS=("staging")
        ;;
    3)
        ENVIRONMENTS=("production" "staging")
        ;;
    *)
        echo -e "${RED}❌ Invalid choice${NC}"
        exit 1
        ;;
esac

# Alert email configuration
echo -e "\n${YELLOW}📧 Alert Configuration:${NC}"
read -p "Enter email for alerts (or press Enter to skip): " alert_email

if [[ -n "$alert_email" ]]; then
    echo -e "${GREEN}✅ Alerts will be sent to: $alert_email${NC}"
else
    echo -e "${YELLOW}⚠️  No email configured - alerts will be disabled${NC}"
fi

# Budget configuration
echo -e "\n${YELLOW}💰 Budget Configuration:${NC}"
read -p "Monthly budget limit in USD (default: 10.00): " budget_limit
budget_limit=${budget_limit:-10.00}
echo -e "${GREEN}✅ Budget limit set to: \$${budget_limit}/month${NC}"

# Deploy for each environment
for env in "${ENVIRONMENTS[@]}"; do
    echo -e "\n${BLUE}🚀 Deploying Dashboards for ${env^^}...${NC}"
    echo "----------------------------------------"
    
    # Create terraform.tfvars
    cat > terraform.tfvars << EOF
aws_region = "$REGION"
environment = "$env"
project_name = "shuky-dev"
alert_email = "$alert_email"
monthly_budget_limit = "$budget_limit"
EOF

    # Initialize Terraform
    echo -e "${YELLOW}📦 Initializing Terraform...${NC}"
    terraform init -upgrade
    
    # Plan deployment
    echo -e "${YELLOW}📋 Planning deployment...${NC}"
    terraform plan -var="environment=$env"
    
    # Confirm deployment
    echo -e "\n${YELLOW}❓ Deploy dashboards for $env? (y/N)${NC}"
    read -p "Confirm: " confirm
    
    if [[ $confirm =~ ^[Yy]$ ]]; then
        echo -e "${BLUE}🔨 Deploying infrastructure...${NC}"
        terraform apply -auto-approve -var="environment=$env"
        
        echo -e "\n${GREEN}🎉 Deployment Complete for $env!${NC}"
        
        # Display outputs
        echo -e "\n${BLUE}📊 Dashboard URLs:${NC}"
        terraform output -json | jq -r '.auth_dashboard_url.value' | xargs -I {} echo -e "${GREEN}🔐 Auth Dashboard: {}${NC}"
        terraform output -json | jq -r '.performance_dashboard_url.value' | xargs -I {} echo -e "${GREEN}🚀 Performance: {}${NC}" 
        terraform output -json | jq -r '.cost_dashboard_url.value' | xargs -I {} echo -e "${GREEN}💰 Cost Monitor: {}${NC}"
        
    else
        echo -e "${YELLOW}⏭️  Skipping deployment for $env${NC}"
    fi
    
    echo ""
done

# Create monitoring script
echo -e "${YELLOW}🔧 Creating monitoring utilities...${NC}"

cat > monitor-dashboards.sh << 'EOF'
#!/bin/bash
# Quick dashboard monitoring script

echo "📊 shuky.dev Dashboard Monitor"
echo "============================="

# Check current costs
echo "💰 Current Month Costs:"
aws ce get-cost-and-usage \
    --time-period Start=$(date -d "$(date +%Y-%m-01)" +%Y-%m-%d),End=$(date +%Y-%m-%d) \
    --granularity MONTHLY \
    --metrics BlendedCost \
    --group-by Type=DIMENSION,Key=SERVICE \
    --query 'ResultsByTime[0].Groups[?Metrics.BlendedCost.Amount>`0.01`][0:5].[Keys[0],Metrics.BlendedCost.Amount]' \
    --output table

echo ""
echo "📈 Recent Alarms:"
aws cloudwatch describe-alarms \
    --state-value ALARM \
    --alarm-name-prefix "shuky-dev" \
    --query 'MetricAlarms[*].[AlarmName,StateReason]' \
    --output table

echo ""
echo "🔗 Quick Links:"
echo "Auth Dashboard: https://console.aws.amazon.com/cloudwatch/home#dashboards:name=shuky-dev-auth-production"
echo "Performance: https://console.aws.amazon.com/cloudwatch/home#dashboards:name=shuky-dev-performance-production"
echo "Cost Monitor: https://console.aws.amazon.com/cloudwatch/home#dashboards:name=shuky-dev-costs-production"
EOF

chmod +x monitor-dashboards.sh

echo -e "\n${GREEN}🎉 Dashboard Deployment Complete!${NC}"
echo -e "${BLUE}📋 Summary:${NC}"
echo -e "  • Dashboards deployed for: ${ENVIRONMENTS[*]}"
echo -e "  • Alert email: ${alert_email:-'Not configured'}"
echo -e "  • Monthly budget: \$${budget_limit}"
echo -e "  • Monitoring script: ./monitor-dashboards.sh"

echo -e "\n${YELLOW}🚀 Next Steps:${NC}"
echo -e "1. Visit the dashboard URLs above"
echo -e "2. Confirm email subscription (check inbox)"  
echo -e "3. Run './monitor-dashboards.sh' for quick status"
echo -e "4. Set up regular monitoring routine"

echo -e "\n${GREEN}✅ Happy monitoring!${NC}"