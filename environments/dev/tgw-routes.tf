# Production and Development can reach Shared Services, but not each other.
resource "aws_ec2_transit_gateway_route" "spoke_to_shared" {
  for_each = toset(local.spokes)

  destination_cidr_block         = module.vpc["shared_services"].cidr_block
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this[each.key].id
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this["shared_services"].id
}

resource "aws_ec2_transit_gateway_route" "shared_to_spoke" {
  for_each = toset(local.spokes)

  destination_cidr_block         = module.vpc[each.key].cidr_block
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this["shared_services"].id
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.key].id
}
