# Lab 2: High Availability

## Overview
This lab runs an Apache web application on EC2 instances in more than one Availability Zone (AZ). An Application Load Balancer (ALB) sends traffic only to healthy instances, and an Auto Scaling Group (ASG) will replace any instances that fail health checks. The group keeps two instances running and has room to grow to four; no scaling policy has been added.

## Diagram
### Architecture Overview
![Architecture Diagram](architecture/lab2_diagram.png)

## AWS Services
| Service | Job |
|------|------|
| Security Groups | Ability to let the internet reach the ALB, and the ALB reach the EC2 instances |
| Launch Template | Builds each instance, including the startup script to install Apache |
| Target Group | Lists the EC2 instances and checks that they answer over HTTP |
| Application Load Balancer (ALB) | Balances requests across healthy EC2 instances |
| Auto Scaling Group (ASG) | Maintains the desired EC2 instances amount across AZs |
| CloudWatch | Collects metrics across the ALB, EC2 instances, and Target Group |

## Lab Key Takeaways
1. If EC2 Instances are failing health checks - look at their logs
2. Make sure to link your load balancer to your ASG
3. Watch the Target Group health checks to see that EC2 instances are healthy
4. Set a min/max of EC2 instances on your ASG
