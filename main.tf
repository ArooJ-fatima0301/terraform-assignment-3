terraform {
  required_version = ">= 1.12.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "aws_region" {
  description = "AWS region in which the practice resources are created."
  type        = string
  default     = "us-east-1"
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "terraform-assignment-3"
      Student     = "Arooj Fatima"
      ManagedBy   = "Terraform"
      Environment = "practice"
    }
  }
}

locals {
  prefix = "terraform-assignment-3"
}

data "aws_availability_zones" "available" {
  state = "available"
}

# Use the current Amazon Linux 2023 x86_64 image for this region.
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# Isolated lab network: no public IP, Internet gateway or NAT gateway.
resource "aws_vpc" "lab" {
  cidr_block           = "10.33.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${local.prefix}-vpc" }
}

resource "aws_subnet" "private" {
  count                   = 2
  vpc_id                  = aws_vpc.lab.id
  cidr_block              = cidrsubnet(aws_vpc.lab.cidr_block, 8, count.index)
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = false

  tags = { Name = "${local.prefix}-subnet-${count.index + 1}" }
}

resource "aws_security_group" "ec2" {
  name        = "${local.prefix}-ec2-sg"
  description = "Isolated EC2 instance; no inbound access"
  vpc_id      = aws_vpc.lab.id
}

resource "aws_security_group" "rds" {
  name        = "${local.prefix}-rds-sg"
  description = "MySQL accessible only from the lab EC2 security group"
  vpc_id      = aws_vpc.lab.id
}

resource "aws_vpc_security_group_ingress_rule" "mysql_from_ec2" {
  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = aws_security_group.ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
}

resource "aws_vpc_security_group_egress_rule" "ec2_to_mysql" {
  security_group_id            = aws_security_group.ec2.id
  referenced_security_group_id = aws_security_group.rds.id
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
}

# Required resource 1: Amazon EC2.
resource "aws_instance" "practice" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.private[0].id
  vpc_security_group_ids      = [aws_security_group.ec2.id]
  associate_public_ip_address = false

  credit_specification {
    cpu_credits = "standard"
  }

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 8
    encrypted             = true
    delete_on_termination = true
  }

  tags = { Name = "${local.prefix}-ec2" }
}

# RDS requires a subnet group spanning at least two Availability Zones.
resource "aws_db_subnet_group" "practice" {
  name       = "${local.prefix}-db-subnets"
  subnet_ids = aws_subnet.private[*].id
}

# Required resource 2: Amazon RDS MySQL.
resource "aws_db_instance" "mysql" {
  identifier                  = "${local.prefix}-mysql"
  engine                      = "mysql"
  engine_version              = "8.4"
  instance_class              = "db.t3.micro"
  allocated_storage           = 20
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = "assignmentdb"
  username                    = "dbadmin"
  manage_master_user_password = true
  db_subnet_group_name        = aws_db_subnet_group.practice.name
  vpc_security_group_ids      = [aws_security_group.rds.id]
  port                        = 3306
  publicly_accessible         = false
  multi_az                    = false
  backup_retention_period     = 0
  skip_final_snapshot         = true
  deletion_protection         = false

  tags = { Name = "${local.prefix}-mysql" }
}

# Required resource 3: Amazon S3. Terraform generates a unique bucket name.
resource "aws_s3_bucket" "practice" {
  bucket_prefix = "arooj-terraform-a3-"
  force_destroy = false
}

resource "aws_s3_bucket_public_access_block" "practice" {
  bucket                  = aws_s3_bucket.practice.id
  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "practice" {
  bucket = aws_s3_bucket.practice.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

output "ec2_instance_id" {
  description = "EC2 instance ID for verification."
  value       = aws_instance.practice.id
}

output "ec2_private_ip" {
  description = "EC2 private IPv4 address."
  value       = aws_instance.practice.private_ip
}

output "mysql_rds_identifier" {
  description = "MySQL RDS instance identifier."
  value       = aws_db_instance.mysql.identifier
}

output "mysql_rds_endpoint" {
  description = "Private RDS endpoint and port."
  value       = aws_db_instance.mysql.endpoint
}

output "s3_bucket_name" {
  description = "Unique S3 bucket name."
  value       = aws_s3_bucket.practice.bucket
}
