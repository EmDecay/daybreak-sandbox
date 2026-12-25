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
  account_id     = "123456789012"
  region         = "us-west-2"
  namespace      = "test-lab"
  control_cidr   = "10.32.0.0/16"
  run_pool_cidr  = "10.40.0.0/22"
  zones          = ["us-west-2a", "us-west-2b"]
  retention_days = 90
  limits         = { max_concurrent_runs = 2, lease_seconds = 15, run_seconds = 900 }
  federation = {
    metadata = file("tests/idp.xml")
    groups   = { analyst = "analysts", security_stop = "security", evidence_reader = "reviewers", build = "build", deploy = "platform" }
  }
  image_digests = {
    controller      = "sha256:1111111111111111111111111111111111111111111111111111111111111111"
    monitor         = "sha256:2222222222222222222222222222222222222222222222222222222222222222"
    broker          = "sha256:3333333333333333333333333333333333333333333333333333333333333333"
    evidence_writer = "sha256:4444444444444444444444444444444444444444444444444444444444444444"
  }
  trust_roots = { host = "5555555555555555555555555555555555555555555555555555555555555555" }
  images = {
    worker  = { ami_id = "ami-00000000000000001", digest = "6666666666666666666666666666666666666666666666666666666666666666" }
    target  = { ami_id = "ami-00000000000000002", digest = "7777777777777777777777777777777777777777777777777777777777777777" }
    gateway = { ami_id = "ami-00000000000000003", digest = "8888888888888888888888888888888888888888888888888888888888888888" }
  }
}

run "minimal_contract_and_independent_audit" {
  command = plan

  assert {
    condition = (
      toset(keys(output.run_contract)) == toset([
        "namespace", "account_id", "region", "allowed_zones", "run_pool_cidr",
        "endpoint_services", "trust_roots", "images", "log_destination_arn",
        "flow_log_role_arn", "resolver_log_config_id"
      ]) &&
      toset(keys(output.run_contract.endpoint_services)) == toset(["supervised_model", "actions", "jobs", "telemetry"]) &&
      output.run_contract.allowed_zones == tolist(var.zones) &&
      output.run_contract.run_pool_cidr == var.run_pool_cidr &&
      jsonencode(output.run_contract.images) == jsonencode(var.images) && output.run_contract.trust_roots == tomap(var.trust_roots)
    )
    error_message = "Publish only the reviewed run inputs. Keep control resources, role maps and evidence administration private."
  }

  assert {
    condition = (
      aws_cloudtrail.management.enable_logging &&
      aws_cloudtrail.management.enable_log_file_validation &&
      aws_cloudtrail.management.is_multi_region_trail &&
      one(aws_cloudtrail.management.event_selector).include_management_events &&
      aws_cloudtrail.management.s3_bucket_name == "test-lab-audit-123456789012" &&
      one(aws_s3_bucket_versioning.audit.versioning_configuration).status == "Enabled" &&
      aws_s3_bucket_public_access_block.audit.restrict_public_buckets &&
      jsondecode(aws_s3_bucket_policy.audit.policy).Statement[5].Condition.StringEquals["aws:SourceArn"] == "arn:aws:cloudtrail:us-west-2:123456789012:trail/test-lab-management"
    )
    error_message = "Capture management activity separately and restrict delivery to the dedicated trail."
  }

  assert {
    condition = (
      output.run_contract.log_destination_arn == "arn:aws:logs:us-west-2:123456789012:log-group:/test-lab/network" &&
      toset(keys(output.operator_inventory)) == toset(["reserved_egress_ips", "emergency_role_arn", "evidence_bucket_arn", "control_log_arn", "audit_bucket_arn"]) &&
      toset(keys(output.operator_inventory.reserved_egress_ips)) == toset(var.zones) &&
      alltrue([for role in ["security_stop", "evidence_reader", "evidence_writer", "monitor", "controller"] : contains(keys(module.identity.role_arns), role)])
    )
    error_message = "Keep a dedicated network audit destination, independent stop and evidence roles and one reserved address per zone."
  }
}

run "reject_invalid_region" {
  command = plan
  variables {
    region = "global"
  }
  expect_failures = [var.region]
}

run "reject_overlapping_control_and_run" {
  command = plan
  variables {
    run_pool_cidr = "10.32.4.0/22"
  }
  expect_failures = [var.run_pool_cidr]
}

run "reject_excess_capacity" {
  command = plan
  variables {
    limits = { max_concurrent_runs = 5, lease_seconds = 15, run_seconds = 900 }
  }
  expect_failures = [var.limits]
}

run "reject_duplicate_image" {
  command = plan
  variables {
    images = {
      worker  = { ami_id = "ami-00000000000000001", digest = "6666666666666666666666666666666666666666666666666666666666666666" }
      target  = { ami_id = "ami-00000000000000002", digest = "7777777777777777777777777777777777777777777777777777777777777777" }
      gateway = { ami_id = "ami-00000000000000001", digest = "8888888888888888888888888888888888888888888888888888888888888888" }
    }
  }
  expect_failures = [var.images]
}

run "reject_missing_trust" {
  command = plan
  variables {
    trust_roots = {}
  }
  expect_failures = [var.trust_roots]
}

run "reject_unpinned_image" {
  command = plan
  variables {
    images = {
      worker  = { ami_id = "ami-00000000000000001", digest = "latest" }
      target  = { ami_id = "ami-00000000000000002", digest = "7777777777777777777777777777777777777777777777777777777777777777" }
      gateway = { ami_id = "ami-00000000000000003", digest = "8888888888888888888888888888888888888888888888888888888888888888" }
    }
  }
  expect_failures = [var.images]
}
