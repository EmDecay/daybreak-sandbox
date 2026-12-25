locals {
  tables = { ledger = "${var.namespace}-ledger", inventory = "${var.namespace}-emergency-inventory" }
  table_arns = {
    for key, name in local.tables : key => "arn:aws:dynamodb:${var.region}:${var.account_id}:table/${name}"
  }
  emergency_roles = toset(["monitor", "security_stop"])
  ec2_prefix      = "arn:aws:ec2:${var.region}:${var.account_id}"
  run_condition = {
    StringEquals = { "ec2:ResourceTag/Namespace" = var.namespace }
    Null         = { "ec2:ResourceTag/RunId" = "false", "ec2:ResourceTag/AttemptId" = "false" }
  }
}

resource "aws_dynamodb_table" "control" {
  for_each                    = local.tables
  name                        = each.value
  billing_mode                = "PAY_PER_REQUEST"
  deletion_protection_enabled = true
  hash_key                    = "id"

  attribute {
    name = "id"
    type = "S"
  }
  point_in_time_recovery {
    enabled = true
  }
  server_side_encryption {
    enabled = true
  }
  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy" "ledger" {
  name = "control-ledger"
  role = basename(var.role_arns["controller"])
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:UpdateItem", "dynamodb:ConditionCheckItem", "dynamodb:Scan"]
      Resource = local.table_arns.ledger
      }, {
      Effect   = "Allow"
      Action   = ["sqs:SendMessage"]
      Resource = local.queue_arn
    }]
  })
}

resource "aws_iam_role_policy" "emergency" {
  for_each = local.emergency_roles
  name     = "independent-isolation"
  role     = basename(var.role_arns[each.key])
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "Inventory"
        Effect   = "Allow"
        Action   = ["dynamodb:GetItem", "dynamodb:Scan"]
        Resource = local.table_arns.inventory
      },
      {
        Sid       = "Reconcile"
        Effect    = "Allow"
        Action    = ["ec2:DescribeInstances", "ec2:DescribeSubnets", "ec2:DescribeNetworkAcls", "ec2:DescribeVpcEndpoints", "ec2:DescribeNetworkInterfaces"]
        Resource  = "*"
        Condition = { StringEquals = { "aws:RequestedRegion" = var.region } }
      },
      {
        Sid       = "Isolate"
        Effect    = "Allow"
        Action    = "ec2:ReplaceNetworkAclAssociation"
        Resource  = "${local.ec2_prefix}:subnet/*"
        Condition = local.run_condition
      },
      {
        Sid      = "DenyAclOnly"
        Effect   = "Allow"
        Action   = "ec2:ReplaceNetworkAclAssociation"
        Resource = "${local.ec2_prefix}:network-acl/*"
        Condition = merge(local.run_condition, {
          StringEquals = merge(local.run_condition.StringEquals, { "ec2:ResourceTag/Isolation" = "deny" })
        })
      },
      {
        Sid       = "Terminate"
        Effect    = "Allow"
        Action    = "ec2:TerminateInstances"
        Resource  = "${local.ec2_prefix}:instance/*"
        Condition = local.run_condition
      }
    ]
  })
}

resource "aws_iam_role_policy" "protect_emergency" {
  name = "protect-emergency-authority"
  role = basename(var.role_arns["deploy"])
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Deny"
      Action   = ["dynamodb:*"]
      Resource = local.table_arns.inventory
      }, {
      Effect    = "Deny"
      Action    = "ec2:ReplaceNetworkAclAssociation"
      Resource  = "${local.ec2_prefix}:network-acl/*"
      Condition = { StringNotEquals = { "ec2:ResourceTag/Isolation" = "deny" } }
      }, {
      Effect    = "Deny"
      Action    = ["ec2:DeleteNetworkAclEntry", "ec2:ReplaceNetworkAclEntry", "ec2:CreateNetworkAclEntry"]
      Resource  = "${local.ec2_prefix}:network-acl/*"
      Condition = { StringEquals = { "ec2:ResourceTag/Isolation" = "deny" } }
    }]
  })
}

output "emergency_role_arn" {
  value = var.role_arns["security_stop"]
}
