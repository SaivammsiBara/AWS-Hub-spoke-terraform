resource "aws_ec2_transit_gateway_route_table" "this" {
  for_each = module.vpc

  transit_gateway_id = aws_ec2_transit_gateway.hub.id

  tags = {
    Name        = "${local.vpcs[each.key].name}-TGW-Route-Table"
    Environment = local.vpcs[each.key].name
    Project     = var.project_tag
  }
}
