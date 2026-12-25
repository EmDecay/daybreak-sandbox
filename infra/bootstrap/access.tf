locals {
  bucket_name = "daybreak-${var.backend_namespace}-${var.account_id}"
  bucket_arn  = "arn:aws:s3:::${local.bucket_name}"
  # The trusted issuer must validate both UUIDs before attaching principal tags.
  prefixes = {
    bootstrap  = "bootstrap"
    foundation = "foundation"
    run        = "runs/$${aws:PrincipalTag/RunId}/$${aws:PrincipalTag/AttemptId}"
  }
  state_arns = { for root, prefix in local.prefixes : root => "${local.bucket_arn}/${prefix}/terraform.tfstate" }
  run_tags = {
    for tag in ["RunId", "AttemptId"] : "aws:RequestTag/${tag}" => "$${aws:PrincipalTag/${tag}}"
  }
}

resource "aws_iam_role" "backend" {
  for_each = local.prefixes
  name     = "${var.backend_namespace}-state-${each.key}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { AWS = var.initial_principal_arn }
      Action    = each.key == "run" ? ["sts:AssumeRole", "sts:TagSession"] : ["sts:AssumeRole"]
      Condition = merge(
        { StringEquals = merge({ "aws:PrincipalTag/StateRoot" = each.key }, each.key == "run" ? local.run_tags : {}) },
        { for operator, values in {
          "ForAllValues:StringEquals" = { "aws:TagKeys" = ["RunId", "AttemptId"] }
          StringLike = {
            for name in keys(local.run_tags) : name => "????????-????-????-????-????????????"
          }
        } : operator => values if each.key == "run" }
      )
    }]
  })
}

resource "aws_iam_role_policy" "state" {
  for_each = local.state_arns
  role     = aws_iam_role.backend[each.key].name
  name     = "state-and-lock"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DiscoverOnlyOwnPrefix"
        Effect    = "Allow"
        Action    = "s3:ListBucket"
        Resource  = local.bucket_arn
        Condition = { StringEquals = { "s3:prefix" = "${local.prefixes[each.key]}/" } }
      },
      {
        Sid      = "State"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:GetObjectVersion", "s3:PutObject"]
        Resource = each.value
      },
      {
        Sid      = "Lock"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "${each.value}.tflock"
      }
    ]
  })
}
