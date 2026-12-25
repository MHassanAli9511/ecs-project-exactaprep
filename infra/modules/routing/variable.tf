variable "vpc_id" {
  description = "The ID of the VPC"
  type        = string
}  

variable "igw_name" {
  description = "The name of the Internet Gateway"
  type        = string
}

variable "route_table_name" {
  description = "The name of the Route Table"
  type        = string
}

variable "subnet_ids" {
  description = "The IDs of the subnets"
  type        = list(string)
}