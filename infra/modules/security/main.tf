# ALB SG
resource "aws_security_group" "alb_sg" {
  vpc_id      = var.vpc_id
  description = "Security group for the ${var.env} ALB"
  tags = {
    Name = "${var.env}-alb-sg"
  }
  # checkov:skip=CKV2_AWS_5:Security group associated with ALB through Terraform module outputs.
}

# ALB SG Ingress Rule - HTTP
resource "aws_vpc_security_group_ingress_rule" "alb_ingress" {
  description       = "Allow HTTP traffic to ALB"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  security_group_id = aws_security_group.alb_sg.id
  cidr_ipv4         = var.allowed_ip
  # checkov:skip=CKV_AWS_260:Port 80 is intentionally exposed for HTTP to HTTPS redirection only.
}

# ALB SG Ingress Rule - HTTPS
resource "aws_vpc_security_group_ingress_rule" "alb_ingress_https" {
  description       = "Allow HTTPS traffic to ALB"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  security_group_id = aws_security_group.alb_sg.id
  cidr_ipv4         = var.allowed_ip
}

# ALB SG Egress Rule - ALB to ECS
resource "aws_vpc_security_group_egress_rule" "alb_egress" {
  description                  = "Egress rule: Allow ALB to communicate with ECS on port 8000"
  from_port                    = 8000
  to_port                      = 8000
  ip_protocol                  = "tcp"
  security_group_id            = aws_security_group.alb_sg.id
  referenced_security_group_id = aws_security_group.ecs_sg.id
}

# ECS SG
resource "aws_security_group" "ecs_sg" {
  vpc_id      = var.vpc_id
  description = "Security group for the ${var.env} ECS"
  tags = {
    Name = "${var.env}-ecs-sg"
  }
  # checkov:skip=CKV2_AWS_5:Security group associated with ECS service through Terraform module outputs.
}

# ECS SG Ingress Rule - ALB to ECS
resource "aws_vpc_security_group_ingress_rule" "ecs_ingress" {
  description                  = "Ingress rule: Allow ALB to communicate with ECS on port 8000"
  from_port                    = 8000
  to_port                      = 8000
  ip_protocol                  = "tcp"
  security_group_id            = aws_security_group.ecs_sg.id
  referenced_security_group_id = aws_security_group.alb_sg.id
}

# ECS SG Egress Rule - ECS to Endpoint
resource "aws_vpc_security_group_egress_rule" "ecs_egress" {
  description                  = "Allow ECS to communicate with Endpoint on port 443"
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  security_group_id            = aws_security_group.ecs_sg.id
  referenced_security_group_id = aws_security_group.endpoint_sg.id
}

# ECS SG Egress Rule - ECS to S3 managed prefix list
resource "aws_vpc_security_group_egress_rule" "ecs_egress_s3" {
  description       = "Allow ECS to communicate with S3 managed prefix list on port 443"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  security_group_id = aws_security_group.ecs_sg.id
  prefix_list_id    = var.s3_prefix_list_id
}

# Endpoint SG
resource "aws_security_group" "endpoint_sg" {
  vpc_id      = var.vpc_id
  description = "Security group for the ${var.env} Endpoint"
  tags = {
    Name = "${var.env}-endpoint-sg"
  }
  # checkov:skip=CKV2_AWS_5:Security group associated with interface VPC endpoints through Terraform module outputs.
}

# Endpoint SG Ingress Rule - Interface Endpoints from ECS
resource "aws_vpc_security_group_ingress_rule" "endpoint_ingress" {
  description                  = "Ingress rule: Allow Interface Endpoints from ECS on port 443"
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  security_group_id            = aws_security_group.endpoint_sg.id
  referenced_security_group_id = aws_security_group.ecs_sg.id
}

