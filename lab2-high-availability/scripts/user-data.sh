#!/bin/bash
# EC2 user data for Amazon Linux 2023.
# install httpd (Linux 2 version)

# Install and start Apache
dnf install -y httpd
systemctl enable httpd
systemctl start httpd

# Retrieve instance metadata using IMDSv2
TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

INSTANCE_ID=$(curl -s \
  -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/instance-id)

AZ=$(curl -s \
  -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/placement/availability-zone)

# Create a simple web page
cat <<EOF > /var/www/html/index.html
<!DOCTYPE html>
<html>
<head>
    <title>AWS High Availability Lab</title>
</head>
<body>
    <h1>AWS High Availability Lab</h1>
    <h2>Web Server is Running!</h2>
    <p>Instance ID: $INSTANCE_ID</p>
    <p>Availability Zone: $AZ</p>
    <p>Application: Apache HTTP Server</p>
</body>
</html>
EOF
