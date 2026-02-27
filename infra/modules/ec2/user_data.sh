#!/bin/bash

# Install and run Docker on the EC2 instance
sudo su
yum update -y
yum install -y docker
service docker start
usermod -a -G docker ec2-user 