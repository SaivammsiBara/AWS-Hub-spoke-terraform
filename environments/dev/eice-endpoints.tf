resource "aws_ec2_instance_connect_endpoint" "this" {
  for_each = module.vpc

  subnet_id = each.value.subnet_ids[0]

  security_group_ids = [
    aws_security_group.eice[each.key].id
  ]

  preserve_client_ip = false

  tags = {
    Name        = "${local.vpcs[each.key].name}-EICE-Endpoint"
    Environment = local.vpcs[each.key].name
    Project     = var.project_tag
  }
}
