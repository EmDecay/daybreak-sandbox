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
  account_id = "123456789012"
  region     = "us-west-2"
  namespace  = "test-lab"
  federation = {
    metadata = file("tests/idp.xml")
    groups = {
      analyst         = "analysts"
      security_stop   = "security"
      evidence_reader = "reviewers"
      build           = "build"
      deploy          = "platform"
    }
  }
}

run "trusted_roles_only" {
  command = plan
  module {
    source = "../modules/identity"
  }

  assert {
    condition = (
      toset(keys(output.role_arns)) == toset(["analyst", "approver", "security_stop", "evidence_reader", "build", "deploy", "controller", "monitor", "broker", "evidence_writer"]) &&
      alltrue([for key, role in aws_iam_role.human :
        one(jsondecode(role.assume_role_policy).Statement).Principal.Federated == "arn:aws:iam::123456789012:saml-provider/test-lab-corporate" &&
        one(jsondecode(role.assume_role_policy).Statement).Condition.StringEquals["SAML:aud"] == "https://us-west-2.signin.aws.amazon.com/saml" &&
        one(jsondecode(role.assume_role_policy).Statement).Condition.StringEquals["aws:RequestTag/ManagedDevice"] == "true" &&
        one(jsondecode(role.assume_role_policy).Statement).Condition.StringEquals["aws:RequestTag/Group"] == var.federation.groups[key == "approver" ? "analyst" : key] &&
        one(jsondecode(role.assume_role_policy).Statement).Condition.Null["sts:SourceIdentity"] == "false"
      ])
    )
    error_message = "Federation must restrict named, managed users to their approved groups, with a separate analyst approval action."
  }

  assert {
    condition = alltrue([for key, role in aws_iam_role.service :
      one(jsondecode(role.assume_role_policy).Statement).Principal.Service == "ecs-tasks.amazonaws.com" &&
      one(jsondecode(role.assume_role_policy).Statement).Condition.StringEquals["aws:SourceAccount"] == var.account_id &&
      one(jsondecode(role.assume_role_policy).Statement).Condition.ArnLike["aws:SourceArn"] == "arn:aws:ecs:us-west-2:123456789012:*"
    ])
    error_message = "Only ECS tasks in the approved account and region may take service roles."
  }

  assert {
    condition = (
      aws_iam_role_policy.publish_images.role == "test-lab-build" &&
      alltrue([for key, policy in aws_iam_role_policy.protect_controls :
        one(jsondecode(policy.policy).Statement).Effect == "Deny" &&
        alltrue([for action in ["sts:AssumeRole", "cloudtrail:StopLogging", "s3:BypassGovernanceRetention", "kms:DisableKey"] :
          contains(one(jsondecode(policy.policy).Statement).Action, action)
        ])
      ])
    )
    error_message = "Protect audit, role separation and retention from normal operators."
  }
}

run "reject_worker_grant" {
  command = plan
  module {
    source = "../modules/identity"
  }
  variables {
    federation = {
      metadata = file("tests/idp.xml")
      groups   = { analyst = "analysts", security_stop = "security", evidence_reader = "reviewers", build = "build", deploy = "platform", worker = "workers" }
    }
  }
  expect_failures = [var.federation]
}

run "reject_shared_analyst_and_stop_group" {
  command = plan
  module {
    source = "../modules/identity"
  }
  variables {
    federation = {
      metadata = file("tests/idp.xml")
      groups   = { analyst = "analysts", security_stop = "analysts", evidence_reader = "reviewers", build = "build", deploy = "platform" }
    }
  }
  expect_failures = [var.federation]
}
