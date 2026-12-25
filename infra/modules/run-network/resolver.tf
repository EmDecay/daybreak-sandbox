# No DNS names are authorized in an unactivated run. Keep a deny-all policy
# independent of the VPC's disabled resolver and the security groups.
resource "aws_route53_resolver_firewall_config" "closed" {
  resource_id        = aws_vpc.run.id
  firewall_fail_open = "DISABLED"
}

resource "aws_route53_resolver_firewall_rule_group" "run" {
  name = "closed-${var.tags.AttemptId}"
  tags = var.tags
}

resource "aws_route53_resolver_firewall_domain_list" "all" {
  name    = "all-${var.tags.AttemptId}"
  domains = ["*"]
  tags    = var.tags
}

resource "aws_route53_resolver_firewall_rule" "deny" {
  name                    = "block-all"
  firewall_rule_group_id  = aws_route53_resolver_firewall_rule_group.run.id
  firewall_domain_list_id = aws_route53_resolver_firewall_domain_list.all.id
  action                  = "BLOCK"
  block_response          = "NXDOMAIN"
  priority                = 100
}

resource "aws_route53_resolver_firewall_rule_group_association" "run" {
  name                   = "closed-${var.tags.AttemptId}"
  firewall_rule_group_id = aws_route53_resolver_firewall_rule_group.run.id
  vpc_id                 = aws_vpc.run.id
  priority               = 101
  tags                   = var.tags
  depends_on             = [aws_route53_resolver_firewall_rule.deny]
}
