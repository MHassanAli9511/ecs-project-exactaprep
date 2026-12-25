# VPC Configuration

module "vpc" {
  source         = "../modules/vpc"
  vpc_cidr_block = "10.1.0.0/22"
  vpc_name       = "prod-vpc"
}

# Public Subnets Configuration
module "public_subnet_a" {
  source            = "../modules/subnet"
  vpc_id            = module.vpc.vpc_id
  cidr_block        = "10.1.0.0/24"
  availability_zone = "eu-north-1a"
  subnet_name       = "prod-public-subnet_a"
}

module "public_subnet_b" {
  source            = "../modules/subnet"
  vpc_id            = module.vpc.vpc_id
  cidr_block        = "10.1.1.0/24"
  availability_zone = "eu-north-1b"
  subnet_name       = "prod-public-subnet_b"
}

# Private Subnets Configuration
module "private_subnet_a" {
  source            = "../modules/subnet"
  vpc_id            = module.vpc.vpc_id
  cidr_block        = "10.1.2.0/24"
  availability_zone = "eu-north-1a"
  subnet_name       = "prod-private-subnet_a"
}

module "private_subnet_b" {
  source            = "../modules/subnet"
  vpc_id            = module.vpc.vpc_id
  cidr_block        = "10.1.3.0/24"
  availability_zone = "eu-north-1b"
  subnet_name       = "prod-private-subnet_b"
}

# Routing 
module "routing" {
  source           = "../modules/routing"
  vpc_id           = module.vpc.vpc_id
  igw_name         = "prod-igw"
  route_table_name = "prod-public-rt"
  subnet_ids       = [module.public_subnet_a.subnet_id, module.public_subnet_b.subnet_id]
}

# Route Table for Private Subnets
resource "aws_route_table" "private_rt" {
  vpc_id = module.vpc.vpc_id
  tags = {
    Name = "prod-private-rt"
  }
}

# Associate Private Subnets with Route Table
resource "aws_route_table_association" "private_subnet_a" {
  subnet_id      = module.private_subnet_a.subnet_id
  route_table_id = aws_route_table.private_rt.id
}

resource "aws_route_table_association" "private_subnet_b" {
  subnet_id      = module.private_subnet_b.subnet_id
  route_table_id = aws_route_table.private_rt.id
}


## Security configuration
module "security" {
  source            = "../modules/security"
  vpc_id            = module.vpc.vpc_id
  env               = "prod"
  allowed_ip        = "0.0.0.0/0"
  s3_prefix_list_id = data.aws_prefix_list.s3_pl.id
}

## Endpoint Configuration
module "vpc_endpoints" {
  source          = "../modules/vpc-endpoints"
  vpc_id          = module.vpc.vpc_id
  region          = var.region
  subnet_ids      = [module.private_subnet_a.subnet_id, module.private_subnet_b.subnet_id]
  route_table_ids = [aws_route_table.private_rt.id]
  ep_sg           = [module.security.endpoint_sg]
}

# Retrieve S3 Prefix List
data "aws_prefix_list" "s3_pl" {
  name = "com.amazonaws.${var.region}.s3"
}

## IAM Configuration
module "iam" {
  source = "../modules/iam"
  env    = "prod"
}

# Application Load Balancer, Listener and Target Group Configuration
module "alb" {
  source          = "../modules/alb"
  env             = "prod"
  security_groups = [module.security.alb_sg_id]
  subnets         = [module.public_subnet_a.subnet_id, module.public_subnet_b.subnet_id]
  vpc_id          = module.vpc.vpc_id
  domain_name     = var.domain_name
}

## ECS Cluster, Service, Task Definition, CloudWatch Log Group
module "ecs" {
  source           = "../modules/ecs"
  env              = "prod"
  subnets          = [module.private_subnet_a.subnet_id, module.private_subnet_b.subnet_id]
  security_groups  = [module.security.ecs_sg_id]
  target_group_arn = module.alb.tg_arn
  depends_on = [
    module.alb,
    module.iam,
    module.vpc_endpoints,
    module.security
  ]
  execution_role_arn = module.iam.ecs_execution_role_arn
  exactaprep_image   = var.exactaprep_image
  region             = var.region
  cpu                = 512
  memory             = 1024
  desired_count      = 2
  retention_in_days  = 30
}

## Route 53 hosted zone and record for tm subdomain
module "route53" {
  source      = "../modules/route53"
  zone_name   = var.hosted_zone_name
  record_name = var.domain_name
  alias_name  = module.alb.alb_dns_name
  alb_zone_id = module.alb.alb_zone_id
}

