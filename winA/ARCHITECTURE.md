# Architecture Explanation

## High-Level Diagram

┌─────────────────────────────────────────┐
│         Internet Users                  │
│        (HTTP port 80)                   │
└────────────┬────────────────────────────┘
             │
             ▼
┌─────────────────────────────────────────┐
│   Application Load Balancer (ALB)       │
│     Health Check: GET /todos            │
└────────┬──────────────────────┬─────────┘
         │                      │
         ▼                      ▼
    ┌─────────┐            ┌─────────┐
    │  EC2 #1 │            │  EC2 #2 │
    │ Node.js │            │ Node.js │
    │ Port3000│            │ Port3000│
    └────┬────┘            └────┬────┘
         │                      │
         └──────────┬───────────┘
                    │
                    ▼
         ┌──────────────────────┐
         │  RDS PostgreSQL      │
         │  Private Subnet      │
         │  Port 5432           │
         └──────────────────────┘

## Network Layout

VPC: 10.0.0.0/16
├── Subnet 1 (ap-south-1a): 10.0.1.0/24
│   └── EC2 instances, ALB
├── Subnet 2 (ap-south-1b): 10.0.2.0/24
│   └── RDS database
└── Internet Gateway
└── Routes 0.0.0.0/0 → IGW

## Security Groups

ALB SG:

  Inbound: Port 80 (HTTP) from 0.0.0.0/0
  Outbound: All

App SG (EC2):

  Inbound: Port 3000 (HTTP) from ALB SG
  Inbound: Port 22 (SSH) from 0.0.0.0/0
  Outbound: All

RDS SG:

  Inbound: Port 5432 from App SG
  Outbound: All

## Traffic Flow

### User Request → Response

1. **User** → `curl http://alb-dns/todos`
2. **ALB** receives on port 80
3. **ALB** checks health (GET /todos on port 3000)
4. **ALB** picks healthy instance (round-robin)
5. **EC2** receives request, queries database
6. **RDS** returns todos
7. **EC2** sends JSON response to ALB
8. **ALB** sends response to user
9. **User** sees: `[{id: 1, task: "..."}]`

### Instance Failure

1. **ASG** monitors instance health
2. Instance fails health check
3. **ASG** terminates failed instance
4. **ASG** launches new instance from template
5. New instance boots, runs user_data script
6. **ALB** adds new instance to healthy pool
7. **User** doesn't notice downtime

## Why This Architecture?

| Component       |                        Why?                         |
|-----------------|-----------------------------------------------------|
| ALB             | Distributes load, single entry point, health checks |
| ASG             | Auto-restarts failed instances, handles scaling     |
| Multi-AZ        | Redundancy: if one AZ fails, other continues        |
| RDS Private     | Data security, not exposed to internet              |
| Security Groups | Principle of least privilege (only needed ports)    |
| CloudWatch      | Visibility, debugging, alerting                     |

## Production Considerations

Not implemented yet (for learning):
- SSL/TLS (HTTPS)
- Auto Scaling based on CPU metrics
- RDS read replicas
- Database backups & point-in-time recovery
- Secrets Manager for credentials
- VPN for private access
- CloudTrail for audit logs