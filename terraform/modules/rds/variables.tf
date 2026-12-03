variable "name" {
  type = string
}

variable "subnet_ids" {
  description = "Private subnets (at least 2 AZs) for the DB subnet group"
  type        = list(string)
}

variable "security_group_ids" {
  type = list(string)
}

variable "engine_version" {
  description = "Postgres MAJOR version only, e.g. 16"
  type        = string
}

variable "instance_class" {
  type = string
}

variable "allocated_storage" {
  type = number
}

variable "db_name" {
  type = string
}

variable "db_user" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}