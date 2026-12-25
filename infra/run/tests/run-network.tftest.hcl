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
  mode              = "A"
  leased_cidr       = "10.10.1.0/24"
  zone              = "us-west-2a"
  endpoint_services = jsondecode(file("tests/foundation.json")).endpoint_services
  tags              = { Namespace = "synthetic-lab", AttemptId = "22222222-2222-4222-8222-222222222222", RunId = "11111111-1111-4111-8111-111111111111" }
}

run "closed_autonomous_network" {
  command = plan
  module {
    source = "../modules/run-network"
  }
  assert {
    condition = (
      aws_route53_resolver_firewall_config.closed.firewall_fail_open == "DISABLED" &&
      one(aws_route53_resolver_firewall_domain_list.all.domains) == "*" &&
      aws_route53_resolver_firewall_rule.deny.action == "BLOCK" &&
      aws_route53_resolver_firewall_rule.deny.block_response == "NXDOMAIN"
    )
    error_message = "Do not resolve names before separate authorization."
  }
  assert {
    condition = (
      !aws_vpc.run.assign_generated_ipv6_cidr_block && !aws_vpc.run.enable_dns_support &&
      length(aws_route_table.local.route) == 0 && length(aws_route_table_association.local) == 4 &&
      length(aws_network_acl.closed.ingress) == 0 && length(aws_network_acl.closed.egress) == 0 &&
      aws_network_acl.closed.tags.Isolation == "deny" && length(aws_default_security_group.closed.egress) == 0 &&
      alltrue([for subnet in aws_subnet.role : !subnet.map_public_ip_on_launch && !subnet.assign_ipv6_address_on_creation]) &&
      length(distinct([for subnet in aws_subnet.role : subnet.cidr_block])) == 4
    )
    error_message = "Require four distinct private IPv4 subnets, no external route and a closed ACL."
  }
  assert {
    condition = (
      length(aws_ec2_instance_connect_endpoint.session) == 0 && !contains(keys(aws_security_group.role), "session") &&
      keys(aws_vpc_endpoint.private) == ["actions", "jobs", "telemetry"] &&
      alltrue([for key, endpoint in aws_vpc_endpoint.private :
        endpoint.service_name == var.endpoint_services[key] && !endpoint.auto_accept &&
        endpoint.vpc_endpoint_type == "Interface" && !endpoint.private_dns_enabled && endpoint.ip_address_type == "ipv4"
      ])
    )
    error_message = "Autonomous networks must omit model and human transport endpoints."
  }
  assert {
    condition = (
      toset([for path in local.paths : "${path.from}/${path.to}"]) == toset([
        "gateway/target", "worker/gateway", "gateway/actions", "worker/jobs",
        "worker/telemetry", "target/telemetry", "gateway/telemetry"
      ]) &&
      length(aws_vpc_security_group_egress_rule.path) == 7 &&
      alltrue([for key, rule in aws_vpc_security_group_egress_rule.path :
        rule.ip_protocol == "tcp" && rule.from_port == 443 && rule.to_port == 443 &&
        rule.cidr_ipv4 == null && rule.cidr_ipv6 == null && rule.prefix_list_id == null &&
        aws_vpc_security_group_ingress_rule.path[key].from_port == rule.from_port &&
        aws_vpc_security_group_ingress_rule.path[key].to_port == rule.to_port
      ])
    )
    error_message = "Reject public egress, direct worker-to-target access, SSH and unreviewed paths."
  }
}

run "supervised_transport_only" {
  command = plan
  module {
    source = "../modules/run-network"
  }
  variables {
    mode = "S"
  }
  assert {
    condition = (
      !one(aws_ec2_instance_connect_endpoint.session).preserve_client_ip &&
      keys(aws_vpc_endpoint.private) == ["actions", "supervised_model", "telemetry"] &&
      local.paths.session.from == "session" && local.paths.session.to == "worker" &&
      aws_vpc_security_group_ingress_rule.path["session"].from_port == 22 &&
      aws_vpc_security_group_ingress_rule.path["session"].to_port == 22 &&
      length(aws_vpc_security_group_ingress_rule.path) == 8
    )
    error_message = "Only S gets a dedicated session to its worker and a supervised model endpoint."
  }
}

run "reject_public_address_space" {
  command = plan
  module {
    source = "../modules/run-network"
  }
  variables {
    leased_cidr = "198.51.100.0/24"
  }
  expect_failures = [var.leased_cidr]
}

run "reject_unreviewed_endpoint" {
  command = plan
  module {
    source = "../modules/run-network"
  }
  variables {
    endpoint_services = merge(jsondecode(file("tests/foundation.json")).endpoint_services, { jobs = "https://example.invalid" })
  }
  expect_failures = [var.endpoint_services]
}
