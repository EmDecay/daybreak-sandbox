module "identity" {
  source     = "../modules/identity"
  account_id = var.account_id
  region     = var.region
  namespace  = var.namespace
  federation = var.federation
  depends_on = [aws_cloudtrail.management]
}

module "evidence" {
  source          = "../modules/evidence"
  account_id      = var.account_id
  region          = var.region
  namespace       = var.namespace
  retention_days  = var.retention_days
  writer_role_arn = module.identity.role_arns.evidence_writer
  reader_role_arn = module.identity.role_arns.evidence_reader
}

module "control_network" {
  source              = "../modules/control-network"
  account_id          = var.account_id
  region              = var.region
  namespace           = var.namespace
  zones               = var.zones
  control_cidr        = var.control_cidr
  evidence_bucket_arn = module.evidence.bucket_arn
}

module "control_services" {
  source                    = "../modules/control-services"
  account_id                = var.account_id
  region                    = var.region
  namespace                 = var.namespace
  vpc_id                    = module.control_network.vpc_id
  subnet_ids                = module.control_network.subnet_ids
  service_security_group_id = module.control_network.service_security_group_id
  role_arns = {
    for key in ["controller", "monitor", "security_stop", "evidence_writer", "deploy", "broker"] :
    key => module.identity.role_arns[key]
  }
  limits              = var.limits
  image_digests       = var.image_digests
  evidence_bucket_arn = module.evidence.bucket_arn
  evidence_key_arn    = module.evidence.key_arn

  # Do not start a task before network policy, role guardrails and the
  # evidence sink are installed, even when their IDs become available first.
  depends_on = [module.control_network, module.identity, module.evidence]
}
