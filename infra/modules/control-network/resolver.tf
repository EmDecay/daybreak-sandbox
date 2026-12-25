locals {
  aws_domain = "${var.region}.amazonaws.com"
  approved_domains = [
    "api.ecr.${local.aws_domain}", "${var.account_id}.dkr.ecr.${local.aws_domain}",
    "logs.${local.aws_domain}", "sts.${local.aws_domain}", "ec2.${local.aws_domain}",
    "kms.${local.aws_domain}", "sqs.${local.aws_domain}", "dynamodb.${local.aws_domain}",
    "s3.${local.aws_domain}", "${trimprefix(var.evidence_bucket_arn, "arn:aws:s3:::")}.s3.${local.aws_domain}",
    "prod-${var.region}-starport-layer-bucket.s3.${local.aws_domain}"
  ]
}

resource "aws_route53_resolver_firewall_config" "closed" {
  resource_id        = aws_vpc.control.id
  firewall_fail_open = "DISABLED"
}

resource "aws_route53_resolver_firewall_rule_group" "control" {
  name = "${var.namespace}-control"
}

resource "aws_route53_resolver_firewall_domain_list" "approved" {
  name    = "${var.namespace}-control-services"
  domains = local.approved_domains
}

resource "aws_route53_resolver_firewall_domain_list" "remaining" {
  name    = "${var.namespace}-all-domains"
  domains = ["*"]
}

resource "aws_route53_resolver_firewall_rule" "approved" {
  name                    = "allow-approved-control-services"
  firewall_rule_group_id  = aws_route53_resolver_firewall_rule_group.control.id
  firewall_domain_list_id = aws_route53_resolver_firewall_domain_list.approved.id
  action                  = "ALLOW"
  priority                = 100
}

resource "aws_route53_resolver_firewall_rule" "remaining" {
  name                    = "block-remaining-domains"
  firewall_rule_group_id  = aws_route53_resolver_firewall_rule_group.control.id
  firewall_domain_list_id = aws_route53_resolver_firewall_domain_list.remaining.id
  action                  = "BLOCK"
  block_response          = "NXDOMAIN"
  priority                = 200
}

resource "aws_route53_resolver_firewall_rule_group_association" "control" {
  name                   = "${var.namespace}-control"
  firewall_rule_group_id = aws_route53_resolver_firewall_rule_group.control.id
  vpc_id                 = aws_vpc.control.id
  priority               = 101
  depends_on             = [aws_route53_resolver_firewall_rule.approved, aws_route53_resolver_firewall_rule.remaining]
}
