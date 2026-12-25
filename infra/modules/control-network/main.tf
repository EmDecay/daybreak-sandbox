locals {
  zones = { for zone in toset(var.zones) : zone => index(var.zones, zone) }
}

resource "aws_vpc" "control" {
  cidr_block           = var.control_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "${var.namespace}-control" }
}

resource "aws_default_security_group" "closed" {
  vpc_id  = aws_vpc.control.id
  ingress = []
  egress  = []
}

resource "aws_internet_gateway" "egress" {
  vpc_id = aws_vpc.control.id
}

resource "aws_subnet" "service" {
  for_each                = local.zones
  vpc_id                  = aws_vpc.control.id
  availability_zone       = each.key
  cidr_block              = cidrsubnet(var.control_cidr, 2, each.value)
  map_public_ip_on_launch = false
}

resource "aws_subnet" "nat" {
  for_each                = local.zones
  vpc_id                  = aws_vpc.control.id
  availability_zone       = each.key
  cidr_block              = cidrsubnet(var.control_cidr, 2, each.value + 2)
  map_public_ip_on_launch = false
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.control.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.egress.id
  }
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.nat
  route_table_id = aws_route_table.public.id
  subnet_id      = each.value.id
}

resource "aws_eip" "egress" {
  for_each = local.zones
  domain   = "vpc"
  tags     = { Name = "${var.namespace}-egress-${each.key}" }
}

resource "aws_nat_gateway" "egress" {
  for_each          = local.zones
  allocation_id     = aws_eip.egress[each.key].id
  subnet_id         = aws_subnet.nat[each.key].id
  connectivity_type = "public"
  depends_on        = [aws_internet_gateway.egress]
}

# No path to the NAT gateways until a reviewed destination and its enforcing
# gateway exist. Gateway endpoints install only their regional prefix routes.
resource "aws_route_table" "private" {
  route    = []
  for_each = local.zones
  vpc_id   = aws_vpc.control.id
  tags     = { Name = "${var.namespace}-private-${each.key}" }
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.service
  route_table_id = aws_route_table.private[each.key].id
  subnet_id      = each.value.id
}

output "vpc_id" {
  value = aws_vpc.control.id
}

output "subnet_ids" {
  value = [for subnet in aws_subnet.service : subnet.id]
}

output "service_security_group_id" {
  value = aws_security_group.services.id
}

output "reserved_egress_ips" {
  description = "For independent registration and failover testing. No external service path is active."
  value       = { for zone, address in aws_eip.egress : zone => address.public_ip }
}
