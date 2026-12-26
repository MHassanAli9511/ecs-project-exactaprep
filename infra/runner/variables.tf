variable "ssh_allowed_cidrs" {
  description = "List of CIDR blocks allowed to access the runner via SSH"
  type        = list(string)
}

variable "enable_runner_bootstrap" {
  description = "Allow the runner to retrieve the GitHub PAT during registration"
  type        = bool
  default     = false
}
