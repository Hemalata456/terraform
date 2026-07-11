terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "ap-south-1"
}

resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  tags                 = { Name = "w1-vpc" }
}

resource "aws_subnet" "main" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "ap-south-1b"
  map_public_ip_on_launch = true
  tags              = { Name = "w1-subnet" }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "w1-igw" }
}

resource "aws_route_table" "main" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }
  tags = { Name = "w1-rt" }
}

resource "aws_route_table_association" "main" {
  subnet_id      = aws_subnet.main.id
  route_table_id = aws_route_table.main.id
}

resource "aws_security_group" "main" {
  name   = "w1-sg"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "w1-sg" }
}

resource "aws_autoscaling_group" "app" {
  name                  = "w2-asg"
  vpc_zone_identifier   = [aws_subnet.main.id, aws_subnet.secondary.id]
  target_group_arns     = [aws_lb_target_group.app.arn]
  health_check_type     = "ELB"
  health_check_grace_period = 300

  min_size         = 2
  max_size         = 3
  desired_capacity = 2

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  tag {
    key                = "Name"
    value              = "w2-instance"
    propagate_at_launch = true
  }
}

resource "aws_lb" "main"{
  name               = "w2-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = [ aws_subnet.main.id, aws_subnet.secondary.id]

  tags = {
    Name = "w2-alb"
  }
}

resource "aws_lb_target_group" "app" {
  name     = "w2-tg"
  port     =  3000
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    path                = "/todos"
    matcher             = "200"
  }
}

resource "aws_lb_listener" "app" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80 
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

resource "aws_security_group" "alb" {
  name   = "w2-alb-sg"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "w2-alb-sg"
  }
}

resource "aws_subnet" "secondary" {
  vpc_id            = aws_vpc.main.id 
  cidr_block        = "10.0.2.0/24"
  availability_zone = "ap-south-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "w2-subnet"
  }
}

resource "aws_route_table_association" "secondary" {
  subnet_id      = aws_subnet.secondary.id
  route_table_id = aws_route_table.main.id
}

resource "aws_security_group" "rds" {
  name   = "w3-rds-sg"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.main.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "w3-rds-sg" }
}

resource "aws_db_subnet_group" "main" {
  name       = "w3-db-subnet"
  subnet_ids = [aws_subnet.main.id, aws_subnet.secondary.id]

  tags = { Name = "w3-db-subnet-group"}
}

resource "aws_db_instance" "main" {
  allocated_storage       = 20
  storage_type            = "gp2"
  engine                  = "postgres"
  engine_version          = "15.18"
  instance_class          = "db.t3.micro"
  db_name                 = "tododb"
  username                = "postgres"
  password                = "password123"
  db_subnet_group_name    = aws_db_subnet_group.main.name 
  vpc_security_group_ids  = [aws_security_group.rds.id]
  skip_final_snapshot     = true
  publicly_accessible     = false
}

resource "aws_cloudwatch_log_group" "app" {
  name              = "/aws/ec2/w4-app"
  retention_in_days = 7

  tags = { Name = "w4-logs" }
}

resource "aws_iam_role" "ec2_cloudwatch" {
  name = "w4-ec2-cloudwatch-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy" "cw_read" {
  role = aws_iam_role.ec2_cloudwatch.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:FilterLogEvents",
        "logs:GetLogEvents",
        "logs:DescribeLogStreams",
        "logs:DescribeLogGroups"
      ]
      Resource = "*"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "cloudwatch" {
  role       = aws_iam_role.ec2_cloudwatch.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_iam_instance_profile" "ec2_profile" {
  name = "w4-ec2-profile"
  role = aws_iam_role.ec2_cloudwatch.name
}

data "aws_ssm_parameter" "amazon_linux" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_launch_template" "app" {
  image_id                    = data.aws_ssm_parameter.amazon_linux.value
  instance_type               = "t3.micro"
  key_name                    = "w1-key"
  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_profile.name
  }

   user_data = base64encode(<<-EOF
              #!/bin/bash
              set -x
              dnf update -y
              dnf install -y nodejs npm amazon-cloudwatch-agent
              dnf install -y postgresql15
              cd /home/ec2-user
              cat > app.js << 'APPEOF'
              ${file("${path.module}/app.js")}
              APPEOF
              npm install pg
              export DB_HOST="${aws_db_instance.main.address}"
              export DB_USER="postgres"
              export DB_PASSWORD="password123"
              export DB_NAME="tododb"
              nohup node app.js > /var/log/app.log 2>&1 &
              /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
              -a fetch-config -m ec2 -s -c file:/dev/stdin << 'CWCONFIG'
              {
                "logs": {
                  "logs_collected": {
                    "files": {
                      "collect_list": [{
                        "file_path": "/var/log/app.log",
                        "log_group_name": "/aws/ec2/w4-app",
                        "log_stream_name": "{instance_id}"
                      }]
                    }
                  }
                },
                "metrics": {
                  "metrics_collected": {
                    "cpu": { 
                      "measurement": [ "cpu_usage_idle" ], 
                      "metrics_collection_interval": 60 
                    },
                    "mem": { 
                      "measurement": [ "mem_used_percent" ], 
                      "metrics_collection_interval": 60 
                    }
                  }
                }
              }
              CWCONFIG
              EOF
  )
  
  vpc_security_group_ids      = [aws_security_group.main.id]

}
resource "aws_cloudwatch_metric_alarm" "cpu" {
  alarm_name           = "w4-high-cpu"
  comparison_operator  = "GreaterThanThreshold"
  evaluation_periods   = 2
  metric_name          = "CPUUtilization"
  namespace            = "AWS/EC2"
  period               = 60
  statistic            = "Average"
  threshold            = 70
  alarm_description    = "alert when CPU > 70%"
  alarm_actions        = [aws_sns_topic.alerts.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.app.name
  }
}


resource "aws_sns_topic" "alerts" {
  name = "w4-alerts"

  tags = { Name = "w4-alerts" }
}

output "alb_dns_name" {
  value = aws_lb.main.dns_name
  description = "Load balancer DNS name"
}

output "rds_endpoint" {
  value = aws_db_instance.main.endpoint
   description = "RDS database endpoint"
}

output "db_name" {
  value       = aws_db_instance.main.db_name
  description = "Database name"
}

output "log_group" {
  value = aws_cloudwatch_log_group.app.name
}

output "sns_topic" {
  value = aws_sns_topic.alerts.arn
}