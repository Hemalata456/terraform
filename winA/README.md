# WIN 1-4: 3-Tier Production App on AWS

## Overview
Deployed a scalable Node.js application on AWS with load balancing, auto-scaling, and database persistence.

## Architecture
[INSERT DIAGRAM HERE]

- **Compute:** Auto Scaling Group (2-3 EC2 instances)
- **Load Balancing:** Application Load Balancer (port 80 → 3000)
- **Database:** RDS PostgreSQL (private subnet)
- **Monitoring:** CloudWatch logs, alarms, SNS notifications
- **Networking:** Multi-AZ VPC with security group chaining

## Tech Stack
- Infrastructure: Terraform
- Application: Node.js (Express-like)
- Database: PostgreSQL
- Cloud: AWS (ap-south-1 region)
- Monitoring: CloudWatch

## Quick Deploy

```bash
# 1. Create SSH key pair
ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N ""

# 2. Deploy
terraform init
terraform apply

# 3. Get ALB DNS
terraform output alb_dns_name

# 4. Test
curl http://<ALB_DNS>/todos
```

## What Each Component Does

### VPC & Networking
- VPC (10.0.0.0/16) isolates all resources
- 2 subnets across AZs for high availability
- Internet Gateway allows inbound traffic
- Route Table directs traffic to IGW

### Load Balancing
- ALB receives traffic on port 80
- Health checks on /todos endpoint (port 3000)
- Routes to healthy instances only

### Auto Scaling
- Launch Template defines instance config
- ASG maintains 2-3 instances
- Auto-respawns failed instances

### Database
- RDS PostgreSQL in private subnet
- Security group chaining (app → RDS on port 5432)
- Automated backups

### Monitoring
- CloudWatch Logs: Stores application logs
- CloudWatch Alarms: Triggers on CPU > 70%
- SNS: Sends email alerts

## Troubleshooting

### "Connection refused" on ALB
- Check health check: `terraform output alb_dns_name`
- SSH into instance: `ssh -i ~/.ssh/id_rsa ec2-user@<IP>`
- Check logs: `tail -f /var/log/app.log`
- Check CloudWatch: `aws logs tail /aws/ec2/win4-app --follow`

### "Database connection failed"
- Verify RDS endpoint: `terraform output rds_endpoint`
- Check security group allows port 5432 from app SG
- Check RDS is in private subnet (no public IP)

### "Health check failing"
- Verify app is running: `ps aux | grep node`
- Check app.log for errors
- Verify security group allows port 3000

## What I Learned

### WIN 1: IaC Basics
- Terraform syntax (resources, providers)
- VPC architecture
- Security groups for SSH access
- Debugging IP whitelisting issues

### WIN 2: High Availability
- ALB distributes traffic across instances
- Auto Scaling Group maintains desired capacity
- Health checks for self-healing
- Multi-AZ deployment

### WIN 3: Networking & Permissions
- Security group chaining (app → DB)
- Private subnets for databases
- Environment variables for DB credentials
- Debugging connection timeouts

### WIN 4: Observability
- CloudWatch Logs for debugging
- Metrics collection (CPU, memory)
- Alarms for proactive alerting
- Log analysis for troubleshooting

## Cost Note
- t3.micro EC2: ~$0.01/hour
- RDS t3.micro: ~$0.016/hour
- ALB: ~$0.16/hour
- **Total:** ~$4-5/day. Destroy after testing: `terraform destroy`

## Next Steps
1. Self-Healing Infrastructure
2. Disaster Recovery

## GitHub
[https://github.com/Hemalata456/terraform]