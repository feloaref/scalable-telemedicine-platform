variable "name" {
  type = string
}

variable "description" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "ingress_rules" {
  description = "Map of rules. Each has a port plus EITHER cidr_ipv4 OR referenced_security_group_id"
  type = map(object({
    description                  = string
    port                         = number
    cidr_ipv4                    = optional(string)
    referenced_security_group_id = optional(string)
  }))
}