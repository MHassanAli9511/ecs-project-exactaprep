resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr_block
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = {
    Name = var.vpc_name
  }
  # checkov:skip=CKV2_AWS_11:VPC Flow Logs deferred due to project scope, additional IAM configuration and time constraints.
}

# Restrict default security group to have no ingress or egress rules
resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.this.id

  ingress = []
  egress  = []
}