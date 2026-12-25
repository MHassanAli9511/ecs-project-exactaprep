variable "ep_sg" {
  description = "Security group IDs for the VPC endpoints"
  type        = list(string)
}

variable "vpc_id" {
  description = "VPC ID for the VPC endpoints"
  type        = string
}

variable "region" {
  description = "AWS region for the VPC endpoints"
  type        = string
}  

variable "subnet_ids" {
  description = "Subnet IDs for the VPC endpoints"
  type        = list(string)
}

variable "route_table_ids" {
  description = "Route table IDs for the S3 endpoint"
  type        = list(string)
}

