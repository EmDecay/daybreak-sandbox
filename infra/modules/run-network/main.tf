locals {
  subnets  = ["worker", "target", "gateway", "access"]
  services = toset(["actions", "telemetry", var.mode == "S" ? "supervised_model" : "jobs"])
  groups   = setunion(toset(["worker", "target", "gateway"]), local.services, var.mode == "S" ? ["session"] : [])
  # Each row produces paired SG rules. No arbitrary address or port is an input.
  paths = merge({
    application    = { from = "worker", to = "gateway", port = 443 }
    target         = { from = "gateway", to = "target", port = 443 }
    actions        = { from = "gateway", to = "actions", port = 443 }
    worker_events  = { from = "worker", to = "telemetry", port = 443 }
    target_events  = { from = "target", to = "telemetry", port = 443 }
    gateway_events = { from = "gateway", to = "telemetry", port = 443 }
    control        = { from = "worker", to = var.mode == "S" ? "supervised_model" : "jobs", port = 443 }
    }, var.mode == "S" ? {
    session = { from = "session", to = "worker", port = 22 }
  } : {})
}

resource "aws_vpc" "run" {
  cidr_block                       = var.leased_cidr
  assign_generated_ipv6_cidr_block = false
  enable_dns_support               = false
  enable_dns_hostnames             = false
  tags                             = var.tags
}

resource "aws_default_security_group" "closed" {
  vpc_id  = aws_vpc.run.id
  ingress = []
  egress  = []
  tags    = var.tags
}

resource "aws_subnet" "role" {
  for_each                        = toset(local.subnets)
  vpc_id                          = aws_vpc.run.id
  availability_zone               = var.zone
  cidr_block                      = cidrsubnet(var.leased_cidr, 2, index(local.subnets, each.key))
  map_public_ip_on_launch         = false
  assign_ipv6_address_on_creation = false
  tags                            = merge(var.tags, { Role = each.key })
}

resource "aws_route_table" "local" {
  vpc_id = aws_vpc.run.id
  route  = []
  tags   = var.tags
}

resource "aws_route_table_association" "local" {
  for_each       = aws_subnet.role
  subnet_id      = each.value.id
  route_table_id = aws_route_table.local.id
}

# This root has no permission switch. No traffic is enabled by the planned SG
# rules alone. Effective activation and emergency authority remain external.
resource "aws_network_acl" "closed" {
  vpc_id     = aws_vpc.run.id
  subnet_ids = [for subnet in aws_subnet.role : subnet.id]
  ingress    = []
  egress     = []
  tags       = merge(var.tags, { Isolation = "deny" })
}

resource "aws_security_group" "role" {
  for_each               = local.groups
  vpc_id                 = aws_vpc.run.id
  description            = "Run-local ${each.key} boundary"
  revoke_rules_on_delete = true
  tags                   = merge(var.tags, { Role = each.key })
}

resource "aws_vpc_security_group_egress_rule" "path" {
  for_each                     = local.paths
  security_group_id            = aws_security_group.role[each.value.from].id
  referenced_security_group_id = aws_security_group.role[each.value.to].id
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
  tags                         = var.tags
}

resource "aws_vpc_security_group_ingress_rule" "path" {
  for_each                     = local.paths
  security_group_id            = aws_security_group.role[each.value.to].id
  referenced_security_group_id = aws_security_group.role[each.value.from].id
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
  tags                         = var.tags
}

resource "aws_vpc_endpoint" "private" {
  for_each            = local.services
  vpc_id              = aws_vpc.run.id
  service_name        = var.endpoint_services[each.key]
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = false
  ip_address_type     = "ipv4"
  auto_accept         = false
  subnet_ids          = [aws_subnet.role["access"].id]
  security_group_ids  = [aws_security_group.role[each.key].id]
  tags                = merge(var.tags, { Role = each.key })
  depends_on          = [aws_network_acl.closed]
}

resource "aws_ec2_instance_connect_endpoint" "session" {
  count              = var.mode == "S" ? 1 : 0
  subnet_id          = aws_subnet.role["access"].id
  preserve_client_ip = false
  security_group_ids = [aws_security_group.role["session"].id]
  tags               = var.tags
  depends_on         = [aws_network_acl.closed]
}
