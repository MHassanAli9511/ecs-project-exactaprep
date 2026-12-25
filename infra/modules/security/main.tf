# ALB SG
resource "aws_security_group" "alb_sg" {
  vpc_id      = var.vpc_id
  description = "Security group for the ${var.env} ALB"
  tags = {
    Name = "${var.env}-alb-sg"
  }
}

# ALB SG Ingress Rule - HTTP
resource "aws_vpc_security_group_ingress_rule" "alb_ingress" {
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  security_group_id = aws_security_group.alb_sg.id
  cidr_ipv4         = var.allowed_ip
}

# ALB SG Ingress Rule - HTTPS
resource "aws_vpc_security_group_ingress_rule" "alb_ingress_https" {
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  security_group_id = aws_security_group.alb_sg.id
  cidr_ipv4         = var.allowed_ip
}

# ALB SG Egress Rule - ALB to ECS
resource "aws_vpc_security_group_egress_rule" "alb_egress" {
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
}

# ECS SG Ingress Rule - ALB to ECS
resource "aws_vpc_security_group_ingress_rule" "ecs_ingress" {
  from_port                    = 8000
  to_port                      = 8000
  ip_protocol                  = "tcp"
  security_group_id            = aws_security_group.ecs_sg.id
  referenced_security_group_id = aws_security_group.alb_sg.id
}

# ECS SG Egress Rule - ECS to Endpoint
resource "aws_vpc_security_group_egress_rule" "ecs_egress" {
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  security_group_id            = aws_security_group.ecs_sg.id
  referenced_security_group_id = aws_security_group.endpoint_sg.id
}

# ECS SG Egress Rule - ECS to S3 managed prefix list
resource "aws_vpc_security_group_egress_rule" "ecs_egress_s3" {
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
}

# Endpoint SG Ingress Rule - Interface Endpoints from ECS
resource "aws_vpc_security_group_ingress_rule" "endpoint_ingress" {
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  security_group_id            = aws_security_group.endpoint_sg.id
  referenced_security_group_id = aws_security_group.ecs_sg.id
}


