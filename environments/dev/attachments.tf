resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  for_each = module.vpc

  transit_gateway_id = aws_ec2_transit_gateway.hub.id
  vpc_id             = each.value.vpc_id
  subnet_ids         = each.value.subnet_ids
  dns_support        = "enable"

  tags = {
    Name        = "${local.vpcs[each.key].name}-TGW-Attachment"
    Environment = local.vpcs[each.key].name
    Project     = var.project_tag
  }
}
