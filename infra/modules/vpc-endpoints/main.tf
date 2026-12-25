locals {
    vpc_endpoint = {
        s3 = {
            service_name      = "com.amazonaws.${var.region}.s3"
            route_table_ids   = var.route_table_ids
            vpc_endpoint_type = "Gateway"
        }
    ecr_api = {
        service_name      = "com.amazonaws.${var.region}.ecr.api"
        subnet_ids        = var.subnet_ids
        vpc_endpoint_type = "Interface"
        private_dns_enabled = true
        security_group_ids = var.ep_sg
    }
    ecr_dkr = {
        service_name      = "com.amazonaws.${var.region}.ecr.dkr"
        subnet_ids        = var.subnet_ids
        vpc_endpoint_type = "Interface"
        private_dns_enabled = true
        security_group_ids = var.ep_sg
    }
    cloudwatch_logs = {
        service_name      = "com.amazonaws.${var.region}.logs"
        subnet_ids        = var.subnet_ids
        vpc_endpoint_type = "Interface"
        private_dns_enabled = true
        security_group_ids = var.ep_sg
    }
    }
}

resource "aws_vpc_endpoint" "vpc_endpoint" {
  for_each = local.vpc_endpoint
  vpc_id            = var.vpc_id
  service_name      = each.value.service_name
  subnet_ids        = lookup(each.value, "subnet_ids", null)
  route_table_ids   = lookup(each.value, "route_table_ids", null)
  vpc_endpoint_type = each.value.vpc_endpoint_type
  private_dns_enabled = lookup(each.value, "private_dns_enabled", null)
  security_group_ids = lookup(each.value, "security_group_ids", null)
}