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
  account_id                 = "123456789012"
  region                     = "us-west-2"
  foundation                 = jsondecode(file("tests/foundation.json"))
  verified_foundation_sha256 = sha256(jsonencode(jsondecode(file("tests/foundation.json"))))
  run_id                     = "11111111-1111-4111-8111-111111111111"
  attempt_id                 = "22222222-2222-4222-8222-222222222222"
  owner_ref                  = "synthetic-operator"
  mode                       = "S"
  zone                       = "us-west-2a"
  leased_cidr                = "10.10.1.0/24"
  target_profile             = "synthetic-health-app"
  policy_digest              = "eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
  worker_image_digest        = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  expires                    = "2099-01-01T00:00:00Z"
  compute                    = { instance_type = "m6i.large", root_gib = 32 }
}

run "supervised" {
  command = plan
  assert {
    condition = (
      aws_flow_log.run.traffic_type == "ALL" &&
      aws_flow_log.run.log_destination == var.foundation.log_destination_arn &&
      aws_flow_log.run.iam_role_arn == var.foundation.flow_log_role_arn &&
      aws_route53_resolver_query_log_config_association.run.resolver_query_log_config_id == var.foundation.resolver_log_config_id
    )
    error_message = "Bind all network and resolver records to the retained foundation audit route."
  }
  assert {
    condition = (
      output.inventory.run_id == var.run_id && output.inventory.attempt_id == var.attempt_id &&
      keys(output.inventory.hosts) == ["gateway", "target", "worker"] &&
      keys(output.inventory.network.endpoints) == ["actions", "supervised_model", "telemetry"] &&
      length(output.inventory.network.supervised_ingress) == 1 &&
      local.tags.OwnerRef == var.owner_ref && local.tags.Namespace == var.foundation.namespace &&
      local.tags.RunId == var.run_id && local.tags.AttemptId == var.attempt_id
    )
    error_message = "Bind the supervised inventory and emergency tags to the authorized attempt."
  }
}

run "autonomous" {
  command = plan
  variables {
    mode        = "A"
    run_id      = "33333333-3333-4333-8333-333333333333"
    attempt_id  = "44444444-4444-4444-8444-444444444444"
    leased_cidr = "10.10.2.0/24"
    zone        = "us-west-2b"
  }
  assert {
    condition = (
      output.inventory.run_id == var.run_id && output.inventory.attempt_id == var.attempt_id &&
      keys(output.inventory.network.endpoints) == ["actions", "jobs", "telemetry"] &&
      length(output.inventory.network.supervised_ingress) == 0 &&
      local.tags.Mode == "A" && local.tags.RunId == var.run_id && local.tags.AttemptId == var.attempt_id
    )
    error_message = "Use an independent autonomous inventory without supervised access."
  }
}

run "reject_hosted" {
  command = plan
  variables {
    mode = "H"
  }
  expect_failures = [var.mode]
}

run "reject_missing_owner" {
  command = plan
  variables {
    owner_ref = ""
  }
  expect_failures = [var.owner_ref]
}

run "reject_malformed_run" {
  command = plan
  variables {
    run_id = "../peer"
  }
  expect_failures = [var.run_id]
}

run "reject_duplicate_attempt" {
  command = plan
  variables {
    attempt_id = "11111111-1111-4111-8111-111111111111"
  }
  expect_failures = [var.attempt_id]
}

run "reject_expired_scope" {
  command = plan
  variables {
    expires = "2000-01-01T00:00:00Z"
  }
  expect_failures = [aws_flow_log.run]
}

run "reject_invalid_expiry" {
  command = plan
  variables {
    expires = "2099-02-31T00:00:00Z"
  }
  expect_failures = [var.expires]
}

run "reject_changed_foundation" {
  command = plan
  variables {
    foundation = merge(jsondecode(file("tests/foundation.json")), { trust_roots = { host = "1111111111111111111111111111111111111111111111111111111111111111" } })
  }
  expect_failures = [var.verified_foundation_sha256]
}

run "reject_wrong_account" {
  command = plan
  variables {
    account_id = "210987654321"
  }
  expect_failures = [var.account_id]
}

run "reject_unapproved_zone" {
  command = plan
  variables {
    zone = "us-west-2c"
  }
  expect_failures = [var.zone]
}

run "reject_out_of_pool" {
  command = plan
  variables {
    leased_cidr = "10.11.1.0/24"
  }
  expect_failures = [var.leased_cidr]
}

run "reject_image_substitution" {
  command = plan
  variables {
    worker_image_digest = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
  }
  expect_failures = [var.worker_image_digest]
}
