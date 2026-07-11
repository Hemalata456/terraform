# Key Learnings from This Project

## Terraform Concepts

### 1. Declarative Infrastructure
- Define desired state, Terraform handles creation
- Idempotent: running apply twice = same result
- Rollback: destroy and reapply

### 2. Resource Dependencies
- Terraform auto-detects dependencies (VPC → Subnet → EC2)
- Explicit dependencies: `depends_on`
- Helps with creation order

### 3. Outputs & State
- `.tfstate` file stores current state (don't commit!)
- `terraform output` retrieves values
- Sensitive outputs need `sensitive = true`

## AWS Concepts

### 1. VPC & Networking
- VPC = private network in AWS
- Subnets divide VPC, route traffic differently
- IGW = bridge between private VPC and internet
- Security Groups = stateful firewalls

### 2. Load Balancing
- ALB makes single entry point for multiple instances
- Health checks ensure only healthy instances receive traffic
- Target groups = pools of instances

### 3. Auto Scaling
- ASG auto-launches/terminates instances
- Desired capacity = target number of instances
- Self-healing: failed instances auto-replaced

### 4. RDS
- Managed database = no ops overhead
- Multi-AZ = automatic failover
- Backups automatic (within retention period)
- Private subnet = not accessible from internet

### 5. Security
- Principle of least privilege (open only needed ports)
- Security group chaining (app → DB)
- IAM roles for instance permissions

## Debugging Skills Learned

| Issue                   |                        Solution                      |
|-------------------------|------------------------------------------------------|
| SSH connection refused  | Check security group CIDR blocks, instance public IP |
| Health check failing    | SSH into instance, check app logs                    |
| Database not connecting | Check security group allows port 5432 from app SG    |
| Slow deployment         | RDS takes 5-7 min, ALB takes 3-5 min                 |
| High costs              | Destroy infrastructure when not testing              |

## Interview Talking Points

1. **Design Decision:** "I chose ALB + ASG because it provides load distribution and auto-healing without manual intervention."

2. **Troubleshooting:** "When health checks failed, I SSHed into the instance, checked logs, and realized the app wasn't starting due to missing npm modules."

3. **Architecture:** "Multi-AZ deployment ensures if one availability zone fails, the app continues running in another."

4. **Metrics:** "Auto Scaling Group reduces MTTR (Mean Time To Recovery) from manual intervention to <2 minutes."
