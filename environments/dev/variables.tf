variable "region" {
  description = "AWS region in which to deploy the hub-and-spoke network."
  type        = string
  default     = "ap-south-1"
}

variable "instance_type" {
  description = "EC2 instance type used by the validation instances."
  type        = string
  default     = "t3.micro"
}

variable "project_tag" {
  description = "Common project tag applied to resources."
  type        = string
  default     = "Hub-and-Spoke"
}
