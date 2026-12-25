variable "vpc_id" {
  description = "The ID of the VPC"
  type        = string
}

variable "env" {
  description = "The environment name (e.g., dev, prod)"
  type        = string
}

variable "allowed_ip" {
  description = "The allowed IP address for ingress"
  type        = string
}

variable "s3_prefix_list_id" {
  description = "The ID of the S3 prefix list"
  type        = string
}