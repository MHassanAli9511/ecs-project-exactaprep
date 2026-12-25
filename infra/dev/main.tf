# Dev VPC configuration
module "vpc" {
  source         = "../modules/vpc"
  vpc_cidr_block = "10.0.0.0/22"
  vpc_name       = "dev-vpc"
}

# Dev Subnet configuration
module "subnet_a" {
  source            = "../modules/subnet"
  vpc_id            = module.vpc.vpc_id
  cidr_block        = "10.0.0.0/24"
  availability_zone = "eu-north-1a"
  subnet_name       = "dev-subnet_a"
}

module "subnet_b" {
  source            = "../modules/subnet"
  vpc_id            = module.vpc.vpc_id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "eu-north-1b"
  subnet_name       = "dev-subnet_b"
}

# Routing configuration
module "routing" {
  source           = "../modules/routing"
  vpc_id           = module.vpc.vpc_id
  igw_name         = "dev-igw"
  route_table_name = "dev-rt"
  subnet_ids       = [module.subnet_a.subnet_id, module.subnet_b.subnet_id]
}

## Security configuration
module "security" {
  source            = "../modules/security"
  vpc_id            = module.vpc.vpc_id
  env               = "dev"
  allowed_ip        = var.allowed_ip
  s3_prefix_list_id = data.aws_prefix_list.s3_pl.id
}

## Endpoint Configuration
module "vpc_endpoints" {
  source          = "../modules/vpc-endpoints"
  vpc_id          = module.vpc.vpc_id
  region          = var.region
  subnet_ids      = [module.subnet_a.subnet_id, module.subnet_b.subnet_id]
  route_table_ids = [module.routing.route_table_id]
  ep_sg           = [module.security.endpoint_sg]
}

# Retrieve S3 Prefix List
data "aws_prefix_list" "s3_pl" {
  name = "com.amazonaws.${var.region}.s3"
}

## IAM Configuration
module "iam" {
  source = "../modules/iam"
  env    = "dev"
}

# Application Load Balancer, Listener and Target Group Configuration
module "alb" {
  source          = "../modules/alb"
  env             = "dev"
  security_groups = [module.security.alb_sg_id]
  subnets         = [module.subnet_a.subnet_id, module.subnet_b.subnet_id]
  vpc_id          = module.vpc.vpc_id
  domain_name     = var.domain_name
}

## ECS Cluster, Service, Task Definition, CloudWatch Log Group
module "ecs" {
  source           = "../modules/ecs"
  env              = "dev"
  subnets          = [module.subnet_a.subnet_id, module.subnet_b.subnet_id]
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
  cpu                = 256
  memory             = 512
  desired_count      = 1
  retention_in_days  = 7
}



## Route 53 hosted zone and record for tm subdomain
module "route53" {
  source      = "../modules/route53"
  zone_name   = var.hosted_zone_name
  record_name = var.domain_name
  alias_name  = module.alb.alb_dns_name
  alb_zone_id = module.alb.alb_zone_id
}
