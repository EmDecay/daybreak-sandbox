# Test-only provider override. These inert strings prevent credential discovery.
provider "aws" {
  region                      = "us-west-2"
  access_key                  = "offline"
  secret_key                  = "offline"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
}

variables {
  account_id          = "123456789012"
  region              = "us-west-2"
  namespace           = "test-lab"
  control_cidr        = "10.32.0.0/16"
  zones               = ["us-west-2a", "us-west-2b"]
  evidence_bucket_arn = "arn:aws:s3:::test-lab-evidence-123456789012"
}

run "private_service_paths" {
  command = plan
  module {
    source = "../modules/control-network"
  }

  assert {
    condition = (
      length(aws_route_table_association.private) == 2 && length(aws_nat_gateway.egress) == 2 &&
      length(aws_eip.egress) == 2 && length(aws_subnet.service) == 2 &&
      alltrue([for zone, subnet in aws_subnet.service :
        !subnet.map_public_ip_on_launch && length(aws_route_table.private[zone].route) == 0 &&
        subnet.cidr_block != aws_subnet.nat[zone].cidr_block
      ]) &&
      one(aws_route_table.public.route).cidr_block == "0.0.0.0/0"
    )
    error_message = "Keep public NAT capacity separate. No private subnet may have a public address or external route."
  }

  assert {
    condition = (
      length(aws_default_security_group.closed.egress) == 0 &&
      aws_vpc_security_group_egress_rule.to_interfaces.from_port == 443 &&
      aws_vpc_security_group_egress_rule.to_interfaces.to_port == 443 &&
      alltrue([for service, endpoint in aws_vpc_endpoint.api :
        endpoint.private_dns_enabled && endpoint.vpc_endpoint_type == "Interface" &&
        one(jsondecode(endpoint.policy).Statement).Condition.StringEquals["aws:PrincipalAccount"] == var.account_id &&
        !contains(one(jsondecode(endpoint.policy).Statement).Action, "*")
      ]) &&
      jsondecode(aws_vpc_endpoint.gateway["s3"].policy).Statement[1].Resource == "${var.evidence_bucket_arn}/*" &&
      jsondecode(aws_vpc_endpoint.gateway["s3"].policy).Statement[1].Action == ["s3:PutObject"]
    )
    error_message = "Require private regional API paths, TLS ports and a scoped evidence destination."
  }

  assert {
    condition = (
      aws_route53_resolver_firewall_config.closed.firewall_fail_open == "DISABLED" &&
      aws_route53_resolver_firewall_rule.remaining.action == "BLOCK" &&
      aws_route53_resolver_firewall_rule.approved.priority < aws_route53_resolver_firewall_rule.remaining.priority &&
      one(aws_route53_resolver_firewall_domain_list.remaining.domains) == "*" &&
      alltrue([for domain in aws_route53_resolver_firewall_domain_list.approved.domains : !strcontains(domain, "*")]) &&
      aws_flow_log.control.traffic_type == "ALL"
    )
    error_message = "Fail closed on DNS policy loss, block unknown domains and log network activity."
  }
}

run "reject_public_control_pool" {
  command = plan
  module {
    source = "../modules/control-network"
  }
  variables {
    control_cidr = "203.0.0.0/16"
  }
  expect_failures = [var.control_cidr]
}

run "reject_duplicate_zone" {
  command = plan
  module {
    source = "../modules/control-network"
  }
  variables {
    zones = ["us-west-2a", "us-west-2a"]
  }
  expect_failures = [var.zones]
}
