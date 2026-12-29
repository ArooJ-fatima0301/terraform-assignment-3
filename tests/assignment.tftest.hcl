# Offline configuration checks: this is NOT a deployment to AWS.
mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["us-east-1a", "us-east-1b"]
    }
  }
  mock_data "aws_ssm_parameter" {
    defaults = {
      value = "ami-0123456789abcdef0"
    }
  }
}

run "verify_practice_configuration" {
  command = plan

  assert {
    condition     = aws_instance.practice.instance_type == "t3.micro" && !aws_instance.practice.associate_public_ip_address
    error_message = "The EC2 instance must be a private t3.micro."
  }

  assert {
    condition     = aws_db_instance.mysql.engine == "mysql" && !aws_db_instance.mysql.publicly_accessible && aws_db_instance.mysql.manage_master_user_password && aws_db_instance.mysql.storage_encrypted
    error_message = "RDS must use private, encrypted MySQL with a managed password."
  }

  assert {
    condition     = length(aws_subnet.private) == 2 && aws_subnet.private[0].availability_zone != aws_subnet.private[1].availability_zone
    error_message = "RDS needs subnets across two availability zones."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.practice.block_public_acls && aws_s3_bucket_public_access_block.practice.block_public_policy && aws_s3_bucket_public_access_block.practice.ignore_public_acls && aws_s3_bucket_public_access_block.practice.restrict_public_buckets
    error_message = "All four S3 public-access blocks must be enabled."
  }
}
