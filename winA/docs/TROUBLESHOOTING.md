# Troubleshooting

## Quick Checks

```bash
terraform output alb_dns_name
curl http://<ALB_DNS>/todos
```

If that works, you're good. If not:

---

## Connection Refused on /todos

**SSH into instance:**
```bash
ssh -i ~/.ssh/id_rsa ec2-user@<INSTANCE_IP>
ps aux | grep node          # Is app running?
tail -f /var/log/app.log    # What's the error?
```

**Usually one of these:**
- App crashed: `npm install pg` was missing
- RDS not ready yet: Wait 5-7 minutes
- Security group blocking port 3000: Check ALB SG allows outbound to App SG

**Fix:** Manually start: `nohup node app.js &`

---

## Can't SSH to Instance

**Issue:** Connection timed out

**Reason:** Either no public IP or security group blocking port 22

**Fix:**
```bash
# Check instance has public IP
aws ec2 describe-instances --query 'Reservations[*].Instances[*].[InstanceId,PublicIpAddress]'

# If none, add to subnet in Terraform:
map_public_ip_on_launch = true
```

---

## Database Connection Error

**Error:** `Error: connect ECONNREFUSED` or timeout

**Check:**
```bash
# Is RDS running?
aws rds describe-db-instances

# From instance, test connection:
ssh -i ~/.ssh/id_rsa ec2-user@<INSTANCE_IP>
nc -zv <RDS_ENDPOINT> 5432
```

**Common issue:** RDS security group doesn't allow port 5432 from App SG

**Fix:** Verify RDS SG has:

Inbound: Port 5432 from App Security Group (not CIDR)

---

## Health Check Failing

**Symptom:** ALB shows instances as "Unhealthy"

**Reason:** App not responding on `/todos` or crashed during startup

**Debug:**
```bash
ssh -i ~/.ssh/id_rsa ec2-user@<INSTANCE_IP>
tail -f /var/log/app.log
curl http://localhost:3000/todos
```

**Usually:** App didn't install dependencies. Manually run: `npm install pg`

---

## RDS Taking Forever

RDS takes 5-7 minutes to become available. This is normal. Check status:

```bash
aws rds describe-db-instances --query 'DBInstances[*].[DBInstanceIdentifier,DBInstanceStatus]'
```

Wait until it shows `available`.

---

## Terraform Validation Error

```bash
terraform validate
```

If error, it's usually:
- Typo in resource name
- Missing dependency (e.g., referencing SG that doesn't exist)
- Wrong argument name

Read the error — it's usually clear.

---

## Still Broken?

When asking for help, include:
1. Error message
2. Output of: `terraform state list`
3. App logs: `tail -f /var/log/app.log`

---

## Nuclear Option

If stuck:
```bash
terraform destroy
terraform apply
```

Takes 15-20 min but usually works.

---

