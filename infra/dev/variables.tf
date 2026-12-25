variable "allowed_ip" {
  description = "The IP address allowed to access the resources"
  type        = string
}

variable "region" {
  description = "The region where resources will be deployed"
  type        = string
  default     = "eu-north-1"
}

variable "exactaprep_image" {
  description = "The Docker image for the ExactaPrep ECS task"
  type        = string
}

variable "domain_name" {
  description = "The domain name for the ACM certificate"
  type        = string
}

variable "hosted_zone_name" {
  description = "The name of the Route 53 hosted zone"
  type        = string
}
