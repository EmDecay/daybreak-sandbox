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
  account_id            = "123456789012"
  region                = "us-west-2"
  initial_principal_arn = "arn:aws:iam::123456789012:role/test-issuer"
  backend_namespace     = "example-lab"
}

run "private_versioned_backend" {
  command = plan

  assert {
    condition = (
      !aws_s3_bucket.state.force_destroy &&
      aws_s3_bucket_public_access_block.state.block_public_acls &&
      aws_s3_bucket_public_access_block.state.block_public_policy &&
      aws_s3_bucket_public_access_block.state.ignore_public_acls &&
      aws_s3_bucket_public_access_block.state.restrict_public_buckets &&
      one(aws_s3_bucket_ownership_controls.state.rule).object_ownership == "BucketOwnerEnforced" &&
      one(aws_s3_bucket_versioning.state.versioning_configuration).status == "Enabled"
    )
    error_message = "State must remain private, versioned and protected against forced deletion."
  }

  assert {
    condition = (
      one(one(aws_s3_bucket_server_side_encryption_configuration.state.rule).apply_server_side_encryption_by_default).sse_algorithm == "aws:kms" &&
      !one(aws_s3_bucket_server_side_encryption_configuration.state.rule).bucket_key_enabled &&
      aws_kms_key.state.enable_key_rotation &&
      output.backend.encrypt && output.backend.use_lockfile &&
      output.backend.allowed_account_ids == [var.account_id]
    )
    error_message = "Require object-scoped KMS encryption, native locking and an account restriction."
  }

  assert {
    condition = (
      output.state_locations.bootstrap.key == "bootstrap/terraform.tfstate" &&
      output.state_locations.foundation.key == "foundation/terraform.tfstate" &&
      output.state_locations.run.key == "runs/<run_id>/<attempt_id>/terraform.tfstate" &&
      alltrue([for root, location in output.state_locations :
        location.key == "${location.workspace_key_prefix}/terraform.tfstate"
      ])
    )
    error_message = "Publish separate state paths by lifetime, run and attempt."
  }

  assert {
    condition = alltrue([for root, role in aws_iam_role.backend :
      one(jsondecode(role.assume_role_policy).Statement).Principal.AWS == var.initial_principal_arn &&
      one(jsondecode(role.assume_role_policy).Statement).Condition.StringEquals["aws:PrincipalTag/StateRoot"] == root
    ])
    error_message = "Backend role trust must require a root-scoped issuer."
  }

  assert {
    condition = alltrue([for tag in ["RunId", "AttemptId"] :
      one(jsondecode(aws_iam_role.backend["run"].assume_role_policy).Statement).Condition.StringEquals["aws:RequestTag/${tag}"] == "$${aws:PrincipalTag/${tag}}"
    ])
    error_message = "An issuer must not choose a sibling run or attempt."
  }

  assert {
    condition = alltrue([for root, policy in aws_iam_role_policy.state :
      length(jsondecode(policy.policy).Statement) == 3 &&
      jsondecode(policy.policy).Statement[0].Condition.StringEquals["s3:prefix"] == "${local.prefixes[root]}/" &&
      jsondecode(policy.policy).Statement[1].Resource == "arn:aws:s3:::daybreak-example-lab-123456789012/${local.prefixes[root]}/terraform.tfstate" &&
      jsondecode(policy.policy).Statement[1].Action == ["s3:GetObject", "s3:GetObjectVersion", "s3:PutObject"] &&
      jsondecode(policy.policy).Statement[2].Resource == "${jsondecode(policy.policy).Statement[1].Resource}.tflock" &&
      jsondecode(policy.policy).Statement[2].Action == ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    ])
    error_message = "Only the matching lock may be deleted. Keep state and listing rights in their assigned prefix."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.state["run"].policy).Statement[1].Resource == "arn:aws:s3:::daybreak-example-lab-123456789012/runs/$${aws:PrincipalTag/RunId}/$${aws:PrincipalTag/AttemptId}/terraform.tfstate"
    error_message = "Run backend access must be bound to both session identifiers."
  }
}

run "missing_account" {
  command = plan
  variables {
    account_id = ""
  }
  expect_failures = [var.account_id]
}

run "invalid_namespace" {
  command = plan
  variables {
    backend_namespace = "../other-root"
  }
  expect_failures = [var.backend_namespace]
}

run "wrong_account_issuer" {
  command = plan
  variables {
    initial_principal_arn = "arn:aws:iam::210987654321:role/test-issuer"
  }
  expect_failures = [var.initial_principal_arn]
}

run "missing_region" {
  command = plan
  variables {
    region = ""
  }
  expect_failures = [var.region]
}
