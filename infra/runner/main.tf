# VPC for the GitHub runner
module "runner_vpc" {
  source         = "../modules/vpc"
  vpc_cidr_block = "10.2.0.0/24"
  vpc_name       = "runner-vpc"
}

# Public subnet for the GitHub runner
module "subnet_public" {
  source            = "../modules/subnet"
  vpc_id            = module.runner_vpc.vpc_id
  cidr_block        = "10.2.0.0/25"
  availability_zone = "eu-north-1a"
  subnet_name       = "public-subnet"
}
# Private subnet for the GitHub runner
module "subnet_private" {
  source            = "../modules/subnet"
  vpc_id            = module.runner_vpc.vpc_id
  cidr_block        = "10.2.0.128/25"
  availability_zone = "eu-north-1a"
  subnet_name       = "private-subnet"
}

# Routing
module "routing" {
  source           = "../modules/routing"
  vpc_id           = module.runner_vpc.vpc_id
  igw_name         = "runner-igw"
  route_table_name = "runner-rt"
  subnet_ids       = [module.subnet_public.subnet_id]
}

# Route Table for Private Subnets
resource "aws_route_table" "private_rt" {
  vpc_id = module.runner_vpc.vpc_id
  tags = {
    Name = "runner-private-rt"
  }
}

# Associate Private Subnet with Route Table
resource "aws_route_table_association" "private_subnet_a" {
  subnet_id      = module.subnet_private.subnet_id
  route_table_id = aws_route_table.private_rt.id
}


resource "aws_nat_gateway" "runner-ngw" {
  allocation_id = aws_eip.runner-ngw.id
  subnet_id     = module.subnet_public.subnet_id

  tags = {
    Name = "runner-ngw"
  }
  depends_on = [module.routing]
}

resource "aws_eip" "runner-ngw" {
  domain = "vpc"
}


# AWS NGW route
resource "aws_route" "private_ngw_route" {
  route_table_id = aws_route_table.private_rt.id
  nat_gateway_id = aws_nat_gateway.runner-ngw.id

  #This is the destination where i want traffic to go through the NAT gateway to
  destination_cidr_block = "0.0.0.0/0"
}

# Security group for HTTPS Outbound Traffic
resource "aws_security_group" "http_https_sg" {
  name        = "allow_tls"
  description = "Allow HTTPS outbound traffic"
  vpc_id      = module.runner_vpc.vpc_id

  tags = {
    Name = "allow_https"
  }
}
resource "aws_security_group_rule" "allow_https_outbound" {
  type              = "egress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.http_https_sg.id
}

resource "aws_security_group_rule" "allow_http_outbound" {
  type              = "egress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.http_https_sg.id
}




# EC2 instance for the GitHub runner
resource "aws_instance" "exactaprep-github-runner" {
  ami                         = "ami-017a10509a07ac66d"
  instance_type               = "t3.medium"
  subnet_id                   = module.subnet_private.subnet_id
  availability_zone           = "eu-north-1a"
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.http_https_sg.id]
  iam_instance_profile        = aws_iam_instance_profile.ep_github_runner_instance_profile.name
  tags = {
    Name = "exactaprep-github-runner"
  }

  depends_on = [
    aws_route.private_ngw_route,
    aws_route_table_association.private_subnet_a,
    aws_iam_role_policy_attachment.ep_github_runner_role_attachment,
    aws_iam_role_policy.runner_secrets,
    aws_security_group_rule.allow_https_outbound,
    aws_security_group_rule.allow_http_outbound
  ]

  root_block_device {
    volume_size           = 30
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  user_data = file("runner-user-data.sh")
}

# IAM role for the GitHub runner EC2 instance
resource "aws_iam_role" "ep_github_runner_role" {
  name = "ep_github_runner_role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ep_github_runner_role_attachment" {
  role       = aws_iam_role.ep_github_runner_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ep_github_runner_instance_profile" {
  name = "ep_github_runner_instance_profile"
  role = aws_iam_role.ep_github_runner_role.name
}

data "aws_secretsmanager_secret" "github_pat" {
  name = "exactaprep/github-pat"
}

resource "aws_iam_role_policy" "runner_secrets" {
  name  = "runner_secrets_policy"
  role  = aws_iam_role.ep_github_runner_role.id
  count = var.enable_runner_bootstrap ? 1 : 0

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action   = "secretsmanager:GetSecretValue"
        Effect   = "Allow"
        Resource = data.aws_secretsmanager_secret.github_pat.arn
      }
    ]
  })
}
