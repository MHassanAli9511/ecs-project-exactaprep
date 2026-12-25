variable "env" {
  description = "The environment for the ALB (e.g., dev, prod)"
  type        = string
}  

variable "security_groups" {
  description = "The security groups to associate with the ALB"
  type        = list(string)
}

variable "subnets" {
  description = "The subnets to associate with the ALB"
  type        = list(string)
}

variable "vpc_id" {
  description = "The VPC ID where the ALB will be deployed"
  type        = string
}   

variable "domain_name" {
  description = "The domain name for the ACM certificate"
  type        = string
}