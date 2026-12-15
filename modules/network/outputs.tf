output "vpc_id" {
  description = "ID of the VPC created by this module."
  value       = aws_vpc.this.id
}

output "cidr_block" {
  description = "IPv4 CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "route_table_id" {
  description = "ID of the private route table shared by this module's subnets."
  value       = aws_route_table.private.id
}

output "subnet_ids" {
  description = "Private subnet IDs in deterministic key order."
  value       = [for key in sort(keys(aws_subnet.private)) : aws_subnet.private[key].id]
}
