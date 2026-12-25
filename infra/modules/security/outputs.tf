output "endpoint_sg" {
  value = aws_security_group.endpoint_sg.id
}

output "ecs_sg_id" {
  value = aws_security_group.ecs_sg.id
}

output "alb_sg_id" {
  value = aws_security_group.alb_sg.id
}

output "alb_egress" {
  value = aws_vpc_security_group_egress_rule.alb_egress.id
}


output "ecs_ingress" {
  value = aws_vpc_security_group_ingress_rule.ecs_ingress.id
}

output "ecs_egress" {
  value = aws_vpc_security_group_egress_rule.ecs_egress.id
}

output "ecs_egress_s3" {
  value = aws_vpc_security_group_egress_rule.ecs_egress_s3.id
}

output "endpoint_ingress" {
  value = aws_vpc_security_group_ingress_rule.endpoint_ingress.id
}