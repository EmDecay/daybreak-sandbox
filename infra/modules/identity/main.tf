resource "aws_iam_saml_provider" "corporate" {
  name                   = "${var.namespace}-corporate"
  saml_metadata_document = var.federation.metadata
}

locals {
  # Approval is a separate action available to the eligible analyst.
  human_groups = merge(var.federation.groups, { approver = var.federation.groups.analyst })
  services     = toset(["controller", "monitor", "broker", "evidence_writer"])
}

resource "aws_iam_role" "human" {
  for_each             = local.human_groups
  name                 = "${var.namespace}-${each.key}"
  max_session_duration = 3600

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = "arn:aws:iam::${var.account_id}:saml-provider/${aws_iam_saml_provider.corporate.name}" }
      Action    = ["sts:AssumeRoleWithSAML", "sts:TagSession", "sts:SetSourceIdentity"]
      Condition = {
        StringEquals = {
          "SAML:aud"                     = "https://${var.region}.signin.aws.amazon.com/saml"
          "SAML:sub_type"                = "persistent"
          "aws:RequestTag/Group"         = each.value
          "aws:RequestTag/ManagedDevice" = "true"
        }
        Null                        = { "sts:SourceIdentity" = "false" }
        "ForAllValues:StringEquals" = { "aws:TagKeys" = ["Group", "ManagedDevice"] }
      }
    }]
  })
}

resource "aws_iam_role" "service" {
  for_each = local.services
  name     = "${var.namespace}-${each.key}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = { "aws:SourceAccount" = var.account_id }
        ArnLike      = { "aws:SourceArn" = "arn:aws:ecs:${var.region}:${var.account_id}:*" }
      }
    }]
  })
}

locals {
  roles = merge(
    { for key, role in aws_iam_role.human : key => { name = role.name, arn = role.arn } },
    { for key, role in aws_iam_role.service : key => { name = role.name, arn = role.arn } }
  )
}

resource "aws_iam_role_policy" "protect_controls" {
  for_each = local.roles
  role     = each.value.name
  name     = "protect-trust-and-audit"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Deny"
      Action = [
        "sts:AssumeRole", "iam:UpdateAssumeRolePolicy", "iam:PutRolePolicy",
        "iam:AttachRolePolicy", "iam:DeleteRolePolicy", "iam:DetachRolePolicy",
        "cloudtrail:StopLogging", "cloudtrail:DeleteTrail", "cloudtrail:UpdateTrail",
        "logs:DeleteLogGroup", "logs:DeleteLogStream", "cloudwatch:DisableAlarmActions",
        "kms:DisableKey", "kms:ScheduleKeyDeletion", "s3:BypassGovernanceRetention",
        "s3:DeleteObjectVersion", "s3:PutObjectRetention", "s3:PutObjectLegalHold"
      ]
      Resource = "*"
    }]
  })
}

resource "aws_iam_role_policy" "publish_images" {
  role = aws_iam_role.human["build"].name
  name = "publish-control-images"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability", "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart", "ecr:CompleteLayerUpload", "ecr:PutImage"
        ]
        Resource = "arn:aws:ecr:${var.region}:${var.account_id}:repository/${var.namespace}/*"
      }
    ]
  })
}

output "role_arns" {
  description = "Distinct roles for approved people and services. Modules grant service-specific access."
  value       = { for role, resource in local.roles : role => resource.arn }
}
