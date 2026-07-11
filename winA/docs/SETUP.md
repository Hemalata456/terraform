# Setup & Deployment Guide

## Prerequisites

```bash
# Install Terraform
# macOS: brew install terraform
# Ubuntu: sudo apt-get install terraform
# Windows: choco install terraform

# Install AWS CLI
aws --version

# Configure AWS credentials
aws configure
# Enter: Access Key, Secret Key, Region (ap-south-1), Format (json)

# Generate SSH keys
ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N ""
```

## Step-by-Step Deployment

### 1. Clone & Setup
```bash
git clone <repo-url>
cd win1-todo-api
```

### 2. Initialize Terraform
```bash
terraform init
```

### 3. Validate Configuration
```bash
terraform validate
```

### 4. Plan Deployment
```bash
terraform plan
```

### 5. Apply Configuration
```bash
terraform apply
```

### 6. Get Outputs
```bash
terraform output alb_dns_name
terraform output rds_endpoint
```

### 7. Test Application
```bash
curl http://<ALB_DNS>/todos
curl -X POST http://<ALB_DNS>/todos \
  -H "Content-Type: application/json" \
  -d '{"task":"Test task"}'
```

## Cleanup

```bash
terraform destroy
# Type 'yes' to confirm
```

## Common Issues

See `TROUBLESHOOTING.md`