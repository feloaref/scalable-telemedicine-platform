variable "name" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "az_count" {
  description = "How many availability zones / public subnets to create"
  type        = number
  default     = 2
}