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
  account_id      = "123456789012"
  region          = "us-west-2"
  namespace       = "example-lab"
  writer_role_arn = "arn:aws:iam::123456789012:role/receiver"
  reader_role_arn = "arn:aws:iam::123456789012:role/auditor"
  retention_days  = 90
}

run "protected_versions" {
  command = plan
  module {
    source = "../modules/evidence"
  }

  assert {
    condition = (
      aws_s3_bucket.evidence.object_lock_enabled && !aws_s3_bucket.evidence.force_destroy &&
      aws_s3_bucket_public_access_block.evidence.block_public_acls &&
      aws_s3_bucket_public_access_block.evidence.block_public_policy &&
      aws_s3_bucket_public_access_block.evidence.ignore_public_acls &&
      aws_s3_bucket_public_access_block.evidence.restrict_public_buckets &&
      one(aws_s3_bucket_ownership_controls.evidence.rule).object_ownership == "BucketOwnerEnforced" &&
      one(aws_s3_bucket_versioning.evidence.versioning_configuration).status == "Enabled" &&
      one(one(aws_s3_bucket_object_lock_configuration.evidence.rule).default_retention).mode == "GOVERNANCE" &&
      one(one(aws_s3_bucket_object_lock_configuration.evidence.rule).default_retention).days == var.retention_days
    )
    error_message = "Require private, owner-controlled versions with an approved governance lock."
  }

  assert {
    condition = (
      anytrue([for rule in aws_s3_bucket_lifecycle_configuration.evidence.rule :
        rule.status == "Enabled" && one(rule.filter).prefix == "records/" &&
        try(one(rule.expiration).days == var.retention_days && one(rule.noncurrent_version_expiration).noncurrent_days == 1, false)
      ]) &&
      anytrue([for rule in aws_s3_bucket_lifecycle_configuration.evidence.rule :
        rule.status == "Enabled" && one(rule.filter).prefix == "records/" &&
        one(rule.expiration).expired_object_delete_marker == true
      ])
    )
    error_message = "Expire current and noncurrent evidence and clear expired delete markers."
  }

  assert {
    condition = (
      aws_kms_key.evidence.enable_key_rotation &&
      one(one(aws_s3_bucket_server_side_encryption_configuration.evidence.rule).apply_server_side_encryption_by_default).sse_algorithm == "aws:kms" &&
      !one(aws_s3_bucket_server_side_encryption_configuration.evidence.rule).bucket_key_enabled &&
      jsondecode(aws_kms_key.evidence.policy).Statement[1].Principal.AWS == var.writer_role_arn &&
      jsondecode(aws_kms_key.evidence.policy).Statement[1].Action == "kms:GenerateDataKey" &&
      jsondecode(aws_kms_key.evidence.policy).Statement[2].Principal.AWS == var.reader_role_arn &&
      jsondecode(aws_kms_key.evidence.policy).Statement[2].Action == "kms:Decrypt"
    )
    error_message = "Require a dedicated rotating key with separate write and decrypt rights."
  }

  assert {
    condition = (
      alltrue([for grant in local.access : (
        grant.Principal.AWS == var.writer_role_arn ?
        grant.Action == ["s3:PutObject"] && grant.Resource == "arn:aws:s3:::example-lab-evidence-123456789012/records/*" :
        grant.Principal.AWS == var.reader_role_arn && alltrue([for action in grant.Action : startswith(action, "s3:Get") || action == "s3:ListBucketVersions"])
      ) if grant.Effect == "Allow"]) &&
      length([for grant in local.access : grant if grant.Effect == "Allow"]) == 3 &&
      alltrue([for action in ["s3:DeleteObject", "s3:DeleteObjectVersion", "s3:BypassGovernanceRetention", "s3:PutObjectRetention"] :
        anytrue([for grant in local.access : try(grant.Effect == "Deny" && grant.Principal == "*" && contains(grant.Action, action), false)])
      ]) &&
      anytrue([for grant in local.access : try(grant.Effect == "Deny" && grant.Condition.Null["s3:if-none-match"] == "true", false)])
    )
    error_message = "Only the receiver may append. No runtime or worker may overwrite, delete or bypass."
  }
}

run "reject_combined_reader_writer" {
  command = plan
  module {
    source = "../modules/evidence"
  }
  variables {
    reader_role_arn = "arn:aws:iam::123456789012:role/receiver"
  }
  expect_failures = [var.reader_role_arn]
}

run "reject_unbounded_retention" {
  command = plan
  module {
    source = "../modules/evidence"
  }
  variables {
    retention_days = 0
  }
  expect_failures = [var.retention_days]
}
