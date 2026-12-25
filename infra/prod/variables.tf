variable "region" {
  description = "The AWS region to deploy resources in"
  type        = string
}

variable "domain_name" {
  description = "The domain name for the application"
  type        = string
}

variable "exactaprep_image" {
  description = "The Docker image for the ExactaPrep application"
  type        = string
}

variable "hosted_zone_name" {
  description = "The hosted zone name for Route 53"
  type        = string
}