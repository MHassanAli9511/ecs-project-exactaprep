variable "env" {
  description = "The environment for the ECS service"
  type        = string
}

variable "subnets" {
  description = "The subnets for the ECS service"
  type        = list(string)
}

variable "security_groups" {
  description = "The security groups for the ECS service"
  type        = list(string)
}

variable "target_group_arn" {
  description = "The ARN of the target group for the ECS service"
  type        = string
}

variable "execution_role_arn" {
  description = "The ARN of the execution role for the ECS task"
  type        = string
}

variable "exactaprep_image" {
  description = "The Docker image for the ExactaPrep ECS task"
  type        = string
}

variable "region" {
  description = "The AWS region for the ECS task"
  type        = string
}

variable "cpu" {    
  description = "The CPU units for the ECS task"
  type        = number
}

variable "memory" {
  description = "The memory for the ECS task"
  type        = number
}

variable "desired_count" {
  description = "The desired count for the ECS service"
  type        = number
}

variable "retention_in_days" {
  description = "The retention period for the CloudWatch log group in days"
  type        = number
}