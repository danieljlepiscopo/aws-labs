# Lab 2: High Availability

In cloud computing, two major concepts stand out: elasticity and scalability. Elasticity refers to a cloud environment's ability to dynamically adjust to network demand. For example, Black Friday shopping, where online shoppers cause a sudden workload for website traffic. Scalability refers to the ability for a cloud environment to maintain persistence with that demand over time. You can think of this as a business: as it grows, the size of clients, workforce, and resources will scale as well.

For this lab, I will deploy a simple web application across two Availability Zones (AZs). With it, an Application Load Balancer (ALB) will distribute requests to the EC2 instances managed by an Auto Scaling Group (ASG). This lab will demonstrate an understanding of these three cloud concepts:
* Load Balancing - ALB distribution of HTTP traffic
* High Availability - EC2 instances deployed across muli-AZ
* Auto Scaling - ASG maintains desired capacity

We will go through these concepts in this sequence: 
1. **Verify Default VPC + AWS Region**
2. **Security Groups**
3. **EC2 Launch Template**
4. **Target Group**
5. **Application Load Balancer**
6. **Auto Scaling Group**
7. **Wrap-Up**

### **Part 1: Verify Default VPC + AWS Region**

To get started with this lab, we should verify that we have the resources needed for this architecture. The ALB, EC2 instances, target group, etc. will all be created in the same region. To do that, we need to verify a few things:

1. AWS Region
* For me, choosing US West (Oregon) or US East (N. Virginia) makes the most sense geographically. In my case, I’m going with US East (N. Virginia).
1. Default VPC
* Checking to make sure that the VPC is `default` and is in the `Available` state is all the verification we need here.
1. Subnet Inspection
* Lastly, we want to make sure that there are subnets in at least two Availability Zones in us-west, which there are.

With these verification checks out of the way, we may proceed with the build-out of this lab.

### Part 2: Security Groups

AWS Security Groups are stateful firewalls that control both the inbound and outbound traffic for AWS services. They allow you to define the rules for the traffic you would like to allow, block inbound traffic by default, and dynamically respond to changes automatically.

For this lab, we will create two security groups for our ALB and EC2s:
1. **alb-sg** - allows incoming HTTP traffic from the internet
2. **webserver-sg** - allows incoming HTTP traffic only from alb-sg

Configuration through the console will look like this:

**alb-sg**
```bash
Name: alb-sg
Description: Allow HTTP traffic to Application Load Balancer
VPC: default VPC
Inbound Rules: HTTP, 80, 0.0.0.0/0
Outbound Rules: Allow all traffic
```

**webserver-sg**
```bash
Name: webserver-sg
Description: Allow HTTP only from ALB
VPC: default VPC
Inbound Rules: Custom, HTTP, TCP, 80, alb-sg
Outbound Rules: Allow all traffic
```

The expected traffic flow will be: `internet -> alb-sg (inbound HTTP 80 from 0.0.0.0/0) -> webserver-sg (inbound TCP 80 from alb-sg) -> EC2 instances`

With the security groups now set up, we can move on to the EC2 launch template.

### **Part 3: EC2 Launch Template**

A Launch Template reminds me of an Agile Playbook - it’s a standardized build specification.

Instead of manually configuring two EC2 instances, we can define the configuration once, and the Auto Scaling Group will use the template to launch the instances.

Here’s how the template is built:

**ha-webserver-template**
```bash
Name: ha-webserver-template
Description: Initial high availability web server
App/OS: Quick Start, Amazon Linux, Amazon Linux 2023 AMI (64-bit x86)
Instance Type: t3.micro
Key Pair: Don't include in launch template
Firewall: webserver-sg
```
* We won’t need SSH access, since we’ll use the startup script for the user data.

Speaking of the startup script, you can view it here: Startup Script

* This script provides each of the EC2 instances with its startup configuration.

The script will:

1. Update Amazon Linux packages.
2. Install Apache.
3. Enable Apache on startup.
4. Retrieve the EC2 instance ID and Availability Zone using IMDSv2.
5. Generate a basic webpage.

With the launch template now created, we can move on to the target group.

### **Part 4: Target Group**

Target Groups define which EC2 instances can receive traffic from the Application Load Balancer (ALB), and how AWS determines if those instances are healthy to begin with. You can think of them as a NOC (Network Operations Center) that monitors if devices are failing audits or are in a healthy state.

Here is how we will configure the target group:

**webserver-tg**
```bash
Name: webserver-tg
Target Type: Instances
Protocol: HTTP
Port: 80
IP Address Type: IPv4
VPC: Default VPC
Protocol Version: HTTP1

Health Checks:
Protocol: HTTP
Path: /
Port: Traffic: Port
Success Code: 200
```

The health check will send an HTTP request to the root page of each EC2 instance, so as long as the web server returns HTTP `200 OK` the EC2 instances will be considered healthy.

With the Target Group verified, let’s now take a look at building out an Application Load Balancer.

### **Part 5: Application Load Balancer**

The Application Load Balancer (ALB) distributes incoming HTTP traffic requests across our EC2 instances. Since it’s at the Application Layer (layer 7) of the OSI model, protocols such as DNS, SMTP, and HTTPS are on the same layer. The ALB serves as an entry point to our web application from the internet—it’s the internet-facing AWS service in our architecture.

**ha-webserver-alb**
```bash
Name: ha-webserver-alb
Scheme: Internet-facing
IP Address Type: IPv4
Network Mapping: us-east-1a, us-east-1b
Security Groups: alb-sg
Listener and Routing: HTTP, 80, Forward to, webserver-tg
```
* We are using HTTP instead of HTTPS, since this is an introductory lab. Most production applications would use HTTPS with a TLS certificate.

With the ALB in the `Active` state, DNS should be working, and it will eventually allow me to access the web application through `ha-webserver-alb-172594998.us-east-1/elb.amazonaws.com`

Let’s now move on to our last step of this lab, creating the Auto Scaling Group (ASG).

### **Part 6: Auto Scaling Group**

An Auto Scaling Group (ASG) will automatically add or remove EC2 instances to meet the demand while maintaining a desired number of healthy instances. You’ll be able to set a minimum and maximum capacity, so as demand increases/decreases, the ASG will be able to adjust. If EC2 instances become unhealthy, based on checks on our Target Group, those EC2 instances will be replaced.

The other great part about ASGs is our introduction to redundancy in AWS. You can spread your capacity across multiple Availability Zones (AZs), so if something happens to an AZ and one goes down, the other will take the load and spin up more EC2 instances to compensate—resilience at its finest.

Here is the Auto Scaling Group configuration:

**ha-webserver-asg**
```bash
ha-webserver-asg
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
* The goal is to have two web servers across two AZs, with the ability to scale up to four, if needed.

I didn’t create a scaling policy for this lab, mainly to see how it looks later and to see the difference between maintaining availability and responding to increased demand.

Once the ASG is deployed, the next part is verifying that the deployed EC2 instances are in a `Healthy` state. I did run into an issue where initially the EC2 instances were in an `Unhealthy` state.

**Troubleshooting**
1. The Target Group had `Unhealthy` EC2 Health checks.
2. I looked at one of the EC2 instance logs for any errors.
3. I checked the startup script and realized I left a space before `#!/bin/bash`
4. I created a new EC2 Launch Template version with the corrected user data script.
5. Terminated all EC2 instances that had the previous launch template.
6. Verified that the new EC2 instances had `Healthy` Health Checks.

Once the troubleshooting was completed, everything was working great!

![Instance A](../screenshots/instance_a.png)
![Instance B](../screenshots/instance_b.png)

### **Wrap-Up**

Elasticity and scalability are the cornerstone of cloud computing, and it goes to show how having resilient systems can help during disaster recovery. Outages are prevalent nowadays, but being able to have a plan in place to combat them means that their effects can hopefully be limited to a smaller scope.
