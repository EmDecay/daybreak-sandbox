resource "aws_kms_key" "evidence" {
  description             = "Redacted lab evidence in ${local.bucket_name}"
  enable_key_rotation     = true
  deletion_window_in_days = 30

  lifecycle {
    prevent_destroy = true
  }

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([{
      Sid       = "KeyAdministration"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${var.account_id}:root" }
      Action = [
        "kms:DescribeKey", "kms:GetKeyPolicy", "kms:PutKeyPolicy", "kms:UpdateKeyDescription",
        "kms:EnableKeyRotation", "kms:GetKeyRotationStatus", "kms:ListResourceTags",
        "kms:TagResource", "kms:UntagResource", "kms:EnableKey", "kms:CancelKeyDeletion"
      ]
      Resource = "*"
      }], [for grant in [
      { role = var.writer_role_arn, action = "kms:GenerateDataKey" },
      { role = var.reader_role_arn, action = "kms:Decrypt" }
      ] : {
      Effect    = "Allow"
      Principal = { AWS = grant.role }
      Action    = grant.action
      Resource  = "*"
      Condition = {
        StringEquals = { "kms:ViaService" = "s3.${var.region}.amazonaws.com" }
        StringLike   = { "kms:EncryptionContext:aws:s3:arn" = local.records }
      }
    }])
  })
}

locals {
  access = [
    {
      Sid       = "RequireTLS"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource  = [local.bucket_arn, "${local.bucket_arn}/*"]
      Condition = { Bool = { "aws:SecureTransport" = "false" } }
    },
    {
      Sid       = "NoDeleteOrRetentionOverride"
      Effect    = "Deny"
      Principal = "*"
      Action    = ["s3:DeleteObject", "s3:DeleteObjectVersion", "s3:BypassGovernanceRetention", "s3:PutObjectRetention"]
      Resource  = "${local.bucket_arn}/*"
    },
    {
      Sid       = "RequireNewRecord"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:PutObject"
      Resource  = "${local.bucket_arn}/*"
      Condition = { Null = { "s3:if-none-match" = "true" } }
    },
    {
      Sid       = "ReceiverOnly"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:PutObject"
      Resource  = "${local.bucket_arn}/*"
      Condition = { ArnNotEquals = { "aws:PrincipalArn" = var.writer_role_arn } }
    },
    {
      Sid       = "RestrictedRead"
      Effect    = "Deny"
      Principal = "*"
      Action    = ["s3:GetObject*", "s3:ListBucketVersions"]
      Resource  = [local.bucket_arn, "${local.bucket_arn}/*"]
      Condition = { ArnNotEquals = { "aws:PrincipalArn" = var.reader_role_arn } }
    },
    {
      Sid       = "Append"
      Effect    = "Allow"
      Principal = { AWS = var.writer_role_arn }
      Action    = ["s3:PutObject"]
      Resource  = local.records
    },
    {
      Sid       = "ReadVersions"
      Effect    = "Allow"
      Principal = { AWS = var.reader_role_arn }
      Action    = ["s3:GetObject", "s3:GetObjectVersion", "s3:GetObjectRetention", "s3:GetObjectLegalHold"]
      Resource  = local.records
    },
    {
      Sid       = "Inventory"
      Effect    = "Allow"
      Principal = { AWS = var.reader_role_arn }
      Action    = ["s3:ListBucketVersions", "s3:GetBucketObjectLockConfiguration"]
      Resource  = local.bucket_arn
    }
  ]
}

resource "aws_s3_bucket_policy" "evidence" {
  bucket     = aws_s3_bucket.evidence.id
  depends_on = [aws_s3_bucket_public_access_block.evidence]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(local.access, [{
      Sid       = "RequireEvidenceKey"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:PutObject"
      Resource  = "${local.bucket_arn}/*"
      Condition = { StringNotEquals = { "s3:x-amz-server-side-encryption-aws-kms-key-id" = aws_kms_key.evidence.arn } }
    }])
  })
}
