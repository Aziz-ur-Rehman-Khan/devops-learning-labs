variable "name" {
  description = "Name prefix for every resource."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,30}$", var.name))
    error_message = "name must be 3-31 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "vpc_id" {
  description = "VPC to create the security group in."
  type        = string
}

variable "subnet_id" {
  description = "Subnet for the instance. Use a private subnet behind a load balancer in production."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type. Limited to small burstable and Graviton types to control cost."
  type        = string
  default     = "t4g.small"

  validation {
    condition     = contains(["t3.micro", "t3.small", "t4g.micro", "t4g.small", "t4g.medium"], var.instance_type)
    error_message = "instance_type must be one of t3.micro, t3.small, t4g.micro, t4g.small, t4g.medium."
  }
}

variable "allowed_http_cidrs" {
  description = "CIDR ranges allowed to reach ports 80 and 443."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.allowed_http_cidrs : can(cidrnetmask(c))])
    error_message = "Every entry in allowed_http_cidrs must be a valid IPv4 CIDR."
  }
}

variable "user_data" {
  description = "cloud-init user data (see lab 13). Changing it replaces the instance."
  type        = string
  default     = null
}

variable "root_volume_size" {
  description = "Root volume size in GiB."
  type        = number
  default     = 20

  validation {
    condition     = var.root_volume_size >= 8 && var.root_volume_size <= 100
    error_message = "root_volume_size must be between 8 and 100 GiB."
  }
}

variable "tags" {
  description = "Extra tags for every resource."
  type        = map(string)
  default     = {}
}
