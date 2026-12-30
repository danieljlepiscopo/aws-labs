# High Availability Lab Steps

## 1. Verify Default VPC + AWS Region
* Made sure that my VPC was the default VPC
* Double checked US East had 2+ AZs

## 2. Security Groups
* **alb-sg** - allows incoming HTTP traffic from the internet
* **webserver-sg** - allows incoming HTTP traffic only from the ALB-SG

### alb-sg
```bash
Name: alb-sg
Description: Allow HTTP traffic to Application Load Balancer
VPC: default VPC
Inbound Rules: HTTP, 80, 0.0.0.0/0
Outbound Rules: Allow all traffic
```

### webserver-sg
```bash
Name: webserver-sg
Description: Allow HTTP only from ALB
VPC: default VPC
Inbound Rules: Custom, HTTP, TCP, 80, alb-sg
Outbound Rules: Allow all traffic
```

## 3. EC2 Launch Template

### ha-webserver-template
```bash
Name: ha-webserver-template
Description: Initial high availability web server
App/OS: Quick Start, Amazon Linux, Amazon Linux 2023 AMI (64-bit x86)
Instance Type: t3.micro
Key Pair: Don't include in launch template
Firewall: webserver-sg
```
Add the startup script
[Startup Script](scripts/user-data.sh)

## 4. Target Group

### webserver-tg
```bash
Name: webserver-tg
Target Type: Instances
Protocol: HTTP
Port: 80
IP Address Type: IPv4
VPC: Default VPC
Protocol Version: HTTP1
```

Health Checks:
```bash
Protocol: HTTP
Path: /
Port: Traffic: Port
Success Code: 200
```
## 5. Application Load Balancer

### ha-webserver-alb
```bash
Name: ha-webserver-alb
Scheme: Internet-facing
IP Address Type: IPv4
Network Mapping: us-east-1a, us-east-1b
Security Groups: alb-sg
Listener and Routing: HTTP, 80, Forward to, webserver-tg
```

## 6. Auto Scaling Group

### ha-webserver-asg
```bash
Name: ha-webserver-asg
Launch Template: ha-webserver-template
Version: Latest
VPC: Default VPC
AZs: us-east-1a, us-east-1b
Load Balancing: webserver-tg
Turn on Elastic Load Balancing: Enabled
Health Check Grace Period: 300 seconds

Desired Capacity: 2
Minimum: 2
Maximum: 4

Automatic scaling - No Scaling Options: Enabled
Instance Maintenance Policy - No Policy: None
Monitoring - Enable group metrics collection within CloudWatch: Enabled
```
