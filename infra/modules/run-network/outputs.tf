output "hosts" {
  value = {
    for role in ["worker", "target", "gateway"] : role => {
      subnet_id         = aws_subnet.role[role].id
      security_group_id = aws_security_group.role[role].id
    }
  }
}

output "inventory" {
  value = {
    vpc_id             = aws_vpc.run.id
    subnets            = { for role, subnet in aws_subnet.role : role => subnet.id }
    security_groups    = { for role, group in aws_security_group.role : role => group.id }
    route_table_id     = aws_route_table.local.id
    closed_acl_id      = aws_network_acl.closed.id
    resolver_group_id  = aws_route53_resolver_firewall_rule_group.run.id
    domain_list_id     = aws_route53_resolver_firewall_domain_list.all.id
    endpoints          = { for role, endpoint in aws_vpc_endpoint.private : role => endpoint.id }
    supervised_ingress = aws_ec2_instance_connect_endpoint.session[*].id
  }
}
