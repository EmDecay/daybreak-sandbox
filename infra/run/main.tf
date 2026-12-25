locals {
  tags = {
    Namespace     = var.foundation.namespace
    RunId         = var.run_id
    AttemptId     = var.attempt_id
    OwnerRef      = var.owner_ref
    Mode          = var.mode
    TargetProfile = var.target_profile
    PolicyDigest  = var.policy_digest
    Expires       = var.expires
  }
}

module "network" {
  source            = "../modules/run-network"
  mode              = var.mode
  zone              = var.zone
  leased_cidr       = var.leased_cidr
  endpoint_services = var.foundation.endpoint_services
  tags              = local.tags
}

resource "aws_flow_log" "run" {
  vpc_id          = module.network.inventory.vpc_id
  traffic_type    = "ALL"
  log_destination = var.foundation.log_destination_arn
  iam_role_arn    = var.foundation.flow_log_role_arn
  tags            = local.tags

  # Provisioning needs a current scope. Cleanup uses the original expiry.
  lifecycle {
    precondition {
      condition     = try(timecmp(var.expires, plantimestamp()) > 0, false)
      error_message = "Provisioning requires a future scope expiry."
    }
  }
}

resource "aws_route53_resolver_query_log_config_association" "run" {
  resolver_query_log_config_id = var.foundation.resolver_log_config_id
  resource_id                  = module.network.inventory.vpc_id
}

module "compute" {
  source  = "../modules/run-compute"
  hosts   = module.network.hosts
  images  = var.foundation.images
  compute = var.compute
  tags    = local.tags

  # Establish the closed network and independent logging before launching hosts.
  depends_on = [module.network, aws_flow_log.run, aws_route53_resolver_query_log_config_association.run]
}

output "inventory" {
  description = "Teardown and independent reconciliation references only. No enrollment or activation is performed."
  value = {
    run_id                      = var.run_id
    attempt_id                  = var.attempt_id
    network                     = module.network.inventory
    hosts                       = module.compute.inventory
    flow_log_id                 = aws_flow_log.run.id
    resolver_log_association_id = aws_route53_resolver_query_log_config_association.run.id
  }
}
