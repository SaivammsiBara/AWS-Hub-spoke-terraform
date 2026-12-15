resource "aws_vpc_security_group_ingress_rule" "ec2_ssh_from_eice" {
  for_each = module.vpc

  security_group_id            = aws_security_group.ec2[each.key].id
  referenced_security_group_id = aws_security_group.eice[each.key].id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  description                  = "Allow SSH from ${local.vpcs[each.key].name} EICE"
}
