output "run_contract" {
  description = "Only this object goes to the trusted external signer. Verify its signature before passing it to a run."
  value = {
    namespace              = var.namespace
    account_id             = var.account_id
    region                 = var.region
    allowed_zones          = var.zones
    run_pool_cidr          = var.run_pool_cidr
    endpoint_services      = module.control_services.endpoint_services
    trust_roots            = var.trust_roots
    images                 = var.images
    log_destination_arn    = module.control_network.log_destination_arn
    flow_log_role_arn      = module.control_network.flow_log_role_arn
    resolver_log_config_id = module.control_network.resolver_log_config_id
  }
}

output "operator_inventory" {
  description = "Restricted inventory for source registration, audit and independent stop. Do not publish to the run root."
  value = {
    reserved_egress_ips = module.control_network.reserved_egress_ips
    emergency_role_arn  = module.control_services.emergency_role_arn
    evidence_bucket_arn = module.evidence.bucket_arn
    control_log_arn     = module.control_services.log_destination_arn
    audit_bucket_arn    = local.audit_bucket_arn
  }
}
