variable "name" {
  description = "Name prefix used for this VPC and its resources."
  type        = string
}

variable "cidr_block" {
  description = "IPv4 CIDR block assigned to the VPC."
  type        = string
}

variable "subnets" {
  description = "Private subnet definitions keyed by subnet name."
  type = map(object({
    cidr_block        = string
    availability_zone = string
  }))
}

variable "tags" {
  description = "Additional tags applied to resources in this module."
  type        = map(string)
  default     = {}
}
