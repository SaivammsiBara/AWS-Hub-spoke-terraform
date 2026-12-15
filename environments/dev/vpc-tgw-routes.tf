resource "aws_route" "spoke_to_shared" {
  for_each = toset(local.spokes)

  route_table_id         = module.vpc[each.key].route_table_id
  destination_cidr_block = module.vpc["shared_services"].cidr_block
  transit_gateway_id     = aws_ec2_transit_gateway.hub.id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}

resource "aws_route" "shared_to_spoke" {
  for_each = toset(local.spokes)

  route_table_id         = module.vpc["shared_services"].route_table_id
  destination_cidr_block = module.vpc[each.key].cidr_block
  transit_gateway_id     = aws_ec2_transit_gateway.hub.id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}
