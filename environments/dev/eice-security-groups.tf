resource "aws_security_group" "eice" {
  for_each = module.vpc

  name        = "${local.vpcs[each.key].name}-EICE-SG"
  description = "Security group for ${local.vpcs[each.key].name} EC2 Instance Connect Endpoint"
  vpc_id      = each.value.vpc_id

  tags = {
    Name        = "${local.vpcs[each.key].name}-EICE-SG"
    Environment = local.vpcs[each.key].name
    Project     = var.project_tag
  }
}

resource "aws_vpc_security_group_egress_rule" "eice_ssh" {
  for_each = module.vpc

  security_group_id            = aws_security_group.eice[each.key].id
  referenced_security_group_id = aws_security_group.ec2[each.key].id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  description                  = "Allow SSH from EICE to ${local.vpcs[each.key].name} EC2 instances"
}
