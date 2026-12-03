variable "region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "eu-central-1"
}

variable "project_name" {
  description = "Prefix used in the names of all resources"
  type        = string
  default     = "telemedicine"
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "instance_type" {
  description = "EC2 size. t3.small is the minimum that can build the Next.js image"
  type        = string
  default     = "t3.small"
}

variable "asg_min" {
  type    = number
  default = 1
}

variable "asg_desired" {
  type    = number
  default = 1
}

variable "asg_max" {
  type    = number
  default = 2
}

variable "cpu_target" {
  description = "Average CPU % the autoscaling group tries to hold"
  type        = number
  default     = 60
}

variable "ssh_allowed_cidrs" {
  description = "Who may SSH in, e.g. [\"1.2.3.4/32\"]. Empty list = SSH closed"
  type        = list(string)
  default     = []
}

variable "key_name" {
  description = "Name of an existing EC2 key pair (only needed for SSH)"
  type        = string
  default     = null
}

variable "repo_url" {
  description = "Git repo the instances clone and run with docker compose"
  type        = string
  default     = "https://github.com/feloaref/scalable-telemedicine-platform.git"
}

variable "repo_branch" {
  type    = string
  default = "main"
}

variable "app_port" {
  description = "Port the app listens on inside the instance"
  type        = number
  default     = 3000
}

variable "db_name" {
  type    = string
  default = "telemedicine"
}

variable "db_user" {
  type    = string
  default = "telemedicine"
}

variable "db_password" {
  description = "Postgres password, letters and digits only, 12+ chars (put it in terraform.tfvars, never in git)"
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[A-Za-z0-9]{12,}$", var.db_password))
    error_message = "db_password must be at least 12 characters, letters and digits only."
  }
}

variable "db_engine_version" {
  description = "Postgres major version for RDS"
  type        = string
  default     = "16"
}

variable "db_instance_class" {
  description = "RDS size. db.t4g.micro is the cheapest burstable class"
  type        = string
  default     = "db.t4g.micro"
}

variable "db_allocated_storage" {
  description = "RDS storage in GB"
  type        = number
  default     = 20
}

variable "jwt_secret" {
  description = "JWT secret for the app (put it in terraform.tfvars, never in git)"
  type        = string
  sensitive   = true
}