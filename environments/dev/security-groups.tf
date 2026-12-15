resource "aws_security_group" "ec2" {
  for_each = module.vpc

  name        = "${local.vpcs[each.key].name}-EC2-SG"
  description = "Security group for ${local.vpcs[each.key].name} EC2 instances"
  vpc_id      = each.value.vpc_id

  tags = {
    Name        = "${local.vpcs[each.key].name}-EC2-SG"
    Environment = local.vpcs[each.key].name
    Project     = var.project_tag
  }
}

resource "aws_vpc_security_group_ingress_rule" "self_icmp" {
  for_each = module.vpc

  security_group_id = aws_security_group.ec2[each.key].id
  cidr_ipv4         = each.value.cidr_block
  ip_protocol       = "icmp"
  from_port         = -1
  to_port           = -1
  description       = "Allow ICMP within ${local.vpcs[each.key].name} VPC"
}

resource "aws_vpc_security_group_ingress_rule" "cross_vpc_icmp" {
  for_each = local.cross_vpc_icmp_rules

  security_group_id = aws_security_group.ec2[each.value.target].id
  cidr_ipv4         = each.value.source_cidr
  ip_protocol       = "icmp"
  from_port         = -1
  to_port           = -1
  description       = each.value.description
}

resource "aws_vpc_security_group_egress_rule" "all" {
  for_each = module.vpc

  security_group_id = aws_security_group.ec2[each.key].id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Allow all outbound traffic"
}
