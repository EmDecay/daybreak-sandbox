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
  account_id                = "123456789012"
  region                    = "us-west-2"
  namespace                 = "example-lab"
  vpc_id                    = "vpc-00000000000000001"
  subnet_ids                = ["subnet-00000000000000001", "subnet-00000000000000002"]
  service_security_group_id = "sg-00000000000000001"
  evidence_bucket_arn       = "arn:aws:s3:::example-lab-evidence-123456789012"
  evidence_key_arn          = "arn:aws:kms:us-west-2:123456789012:key/11111111-1111-4111-b111-111111111111"
  limits                    = { max_concurrent_runs = 2, lease_seconds = 15, run_seconds = 600 }
  role_arns = {
    for name in ["controller", "broker", "monitor", "evidence_writer", "deploy", "security_stop"] :
    name => "arn:aws:iam::123456789012:role/${name}"
  }
  image_digests = {
    for name in ["controller", "broker", "monitor", "evidence_writer"] : name => "sha256:${sha256(name)}"
  }
}

run "independent_emergency_authority" {
  command = plan
  module {
    source = "../modules/control-services"
  }

  assert {
    condition = (
      output.emergency_role_arn == var.role_arns["security_stop"] &&
      toset(keys(aws_iam_role_policy.emergency)) == toset(["monitor", "security_stop"]) &&
      alltrue([for name, policy in aws_iam_role_policy.emergency :
        policy.role == basename(var.role_arns[name]) &&
        jsondecode(policy.policy).Statement[0].Resource == "arn:aws:dynamodb:us-west-2:123456789012:table/example-lab-emergency-inventory" &&
        jsondecode(policy.policy).Statement[3].Condition.StringEquals["ec2:ResourceTag/Isolation"] == "deny" &&
        jsondecode(policy.policy).Statement[4].Action == "ec2:TerminateInstances" &&
        jsondecode(policy.policy).Statement[4].Condition.StringEquals["ec2:ResourceTag/Namespace"] == var.namespace &&
        jsondecode(policy.policy).Statement[4].Condition.Null["ec2:ResourceTag/AttemptId"] == "false"
      ]) &&
      aws_iam_role_policy.protect_emergency.role == basename(var.role_arns["deploy"]) &&
      alltrue([for grant in jsondecode(aws_iam_role_policy.protect_emergency.policy).Statement : grant.Effect == "Deny"]) &&
      jsondecode(aws_iam_role_policy.protect_emergency.policy).Statement[1].Condition.StringNotEquals["ec2:ResourceTag/Isolation"] == "deny"
    )
    error_message = "Only the monitor and security role may isolate runs independently of deployment."
  }

  assert {
    condition = (
      aws_dynamodb_table.control["inventory"].name != aws_dynamodb_table.control["ledger"].name &&
      alltrue([for table in aws_dynamodb_table.control :
        table.deletion_protection_enabled && one(table.point_in_time_recovery).enabled && one(table.server_side_encryption).enabled
      ]) &&
      aws_sqs_queue.inventory.sqs_managed_sse_enabled &&
      aws_iam_role_policy.inventory.role == "monitor" &&
      jsondecode(aws_iam_role_policy.ledger.policy).Statement[1].Action == ["sqs:SendMessage"] &&
      aws_cloudwatch_metric_alarm.inventory_backlog.threshold == var.limits.lease_seconds
    )
    error_message = "Keep inventory protected outside the runtime ledger and alert on unconfirmed updates."
  }

  assert {
    condition = (
      toset(keys(aws_vpc_endpoint_service.run)) == toset(["supervised_model", "actions", "jobs", "telemetry"]) &&
      alltrue([for key, service in aws_vpc_endpoint_service.run :
        service.acceptance_required && one(service.allowed_principals) == var.role_arns["deploy"] &&
        aws_lb.private[key].internal && aws_lb_listener.private[key].port == 443 &&
        aws_lb_target_group.task[key].target_type == "ip"
      ]) &&
      length(distinct([for rule in aws_vpc_security_group_ingress_rule.receive : rule.from_port])) == 4
    )
    error_message = "Require four distinct private listeners with explicit endpoint acceptance and a scoped consumer."
  }

  assert {
    condition = (
      alltrue([for name, task in aws_ecs_task_definition.service :
        task.task_role_arn == var.role_arns[name] && task.network_mode == "awsvpc" &&
        one(jsondecode(task.container_definitions)).readonlyRootFilesystem &&
        endswith(one(jsondecode(task.container_definitions)).image, "@${var.image_digests[name]}") &&
        aws_ecs_service.control[name].desired_count == 0 &&
        !aws_ecs_service.control[name].enable_execute_command &&
        !one(aws_ecs_service.control[name].network_configuration).assign_public_ip
      ]) &&
      length(aws_ecs_service.control["monitor"].load_balancer) == 0 &&
      toset([for listener in aws_ecs_service.control["broker"].load_balancer : listener.container_port]) == toset([8443, 8444])
    )
    error_message = "Require pinned private, inactive tasks with an independent monitor and no interactive execution."
  }
}

run "reject_missing_capacity" {
  command = plan
  module {
    source = "../modules/control-services"
  }
  variables {
    limits = { max_concurrent_runs = null, lease_seconds = 15, run_seconds = 600 }
  }
  expect_failures = [var.limits]
}

run "reject_unbounded_lease" {
  command = plan
  module {
    source = "../modules/control-services"
  }
  variables {
    limits = { max_concurrent_runs = 2, lease_seconds = 16, run_seconds = 600 }
  }
  expect_failures = [var.limits]
}

run "reject_shared_stop_role" {
  command = plan
  module {
    source = "../modules/control-services"
  }
  variables {
    role_arns = {
      for name in ["controller", "broker", "monitor", "evidence_writer", "deploy", "security_stop"] :
      name => "arn:aws:iam::123456789012:role/${name == "security_stop" ? "deploy" : name}"
    }
  }
  expect_failures = [var.role_arns]
}
