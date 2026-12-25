locals {
  trail_name       = "${var.namespace}-management"
  trail_arn        = "arn:aws:cloudtrail:${var.region}:${var.account_id}:trail/${local.trail_name}"
  audit_bucket_arn = "arn:aws:s3:::${var.namespace}-audit-${var.account_id}"
  audit_objects    = "${local.audit_bucket_arn}/AWSLogs/${var.account_id}/*"
}

# CloudTrail delivers its own records and digests. It cannot write to the
# application evidence sink or depend on the receiver being operational.
resource "aws_s3_bucket" "audit" {
  bucket        = "${var.namespace}-audit-${var.account_id}"
  force_destroy = false
  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_public_access_block" "audit" {
  bucket                  = aws_s3_bucket.audit.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "audit" {
  bucket = aws_s3_bucket.audit.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "audit" {
  bucket = aws_s3_bucket.audit.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_policy" "audit" {
  bucket     = aws_s3_bucket.audit.id
  depends_on = [aws_s3_bucket_public_access_block.audit]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Deny"
        Action    = "s3:*"
        Principal = "*"
        Resource  = [local.audit_bucket_arn, "${local.audit_bucket_arn}/*"]
        Condition = { Bool = { "aws:SecureTransport" = "false" } }
      },
      {
        Effect    = "Deny"
        Action    = ["s3:DeleteObject", "s3:DeleteObjectVersion"]
        Principal = "*"
        Resource  = local.audit_objects
      },
      {
        Effect    = "Deny"
        Action    = "s3:PutObject"
        Principal = "*"
        Resource  = local.audit_objects
        Condition = { ArnNotEquals = { "aws:SourceArn" = local.trail_arn } }
      },
      {
        Effect    = "Deny"
        Action    = "s3:GetObject*"
        Principal = "*"
        Resource  = local.audit_objects
        Condition = { ArnNotEquals = { "aws:PrincipalArn" = "arn:aws:iam::${var.account_id}:role/${var.namespace}-evidence_reader" } }
      },
      {
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = "s3:GetBucketAcl"
        Resource  = local.audit_bucket_arn
        Condition = { StringEquals = { "aws:SourceArn" = local.trail_arn } }
      },
      {
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = local.audit_objects
        Condition = {
          StringEquals = {
            "aws:SourceArn" = local.trail_arn
            "s3:x-amz-acl"  = "bucket-owner-full-control"
          }
        }
      }
    ]
  })
}

resource "aws_cloudtrail" "management" {
  name                          = local.trail_name
  s3_bucket_name                = aws_s3_bucket.audit.bucket
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_logging                = true
  enable_log_file_validation    = true

  event_selector {
    read_write_type           = "All"
    include_management_events = true
  }

  depends_on = [aws_s3_bucket_policy.audit, aws_s3_bucket_versioning.audit, aws_s3_bucket_server_side_encryption_configuration.audit]
  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy" "audit_review" {
  name = "read-management-audit"
  role = basename(module.identity.role_arns.evidence_reader)
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:GetObjectVersion"]
        Resource = local.audit_objects
      },
      {
        Effect    = "Allow"
        Action    = ["s3:ListBucket", "s3:ListBucketVersions"]
        Resource  = local.audit_bucket_arn
        Condition = { StringLike = { "s3:prefix" = "AWSLogs/${var.account_id}/*" } }
      }
    ]
  })
}
