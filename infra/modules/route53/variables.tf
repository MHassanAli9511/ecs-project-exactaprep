variable "zone_name" {
  description = "The name of the Route 53 hosted zone"
  type        = string
}

variable "record_name" {
  description = "The name of the Route 53 record"
  type        = string
}

variable "alias_name" {
  description = "The alias name for the Route 53 record"
  type        = string
}

variable "alb_zone_id" {
  description = "The zone ID of the ALB"
  type        = string
}

