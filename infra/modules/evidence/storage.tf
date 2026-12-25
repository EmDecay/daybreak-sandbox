locals {
  bucket_name = "${var.namespace}-evidence-${var.account_id}"
  bucket_arn  = "arn:aws:s3:::${local.bucket_name}"
  records     = "${local.bucket_arn}/records/*"
}

resource "aws_s3_bucket" "evidence" {
  bucket              = local.bucket_name
  force_destroy       = false
  object_lock_enabled = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_public_access_block" "evidence" {
  bucket                  = aws_s3_bucket.evidence.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "evidence" {
  bucket = aws_s3_bucket.evidence.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "evidence" {
  bucket = aws_s3_bucket.evidence.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_object_lock_configuration" "evidence" {
  bucket = aws_s3_bucket_versioning.evidence.bucket
  rule {
    default_retention {
      mode = "GOVERNANCE"
      days = var.retention_days
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "evidence" {
  bucket = aws_s3_bucket_object_lock_configuration.evidence.bucket
  rule {
    id     = "redacted-records"
    status = "Enabled"
    filter {
      prefix = "records/"
    }
    expiration {
      days = var.retention_days
    }
    # Expiring the current version creates a marker. Object Lock and legal
    # holds still protect each older version until it may actually be purged.
    noncurrent_version_expiration {
      noncurrent_days = 1
    }
  }
  rule {
    id     = "expired-markers"
    status = "Enabled"
    filter {
      prefix = "records/"
    }
    expiration {
      expired_object_delete_marker = true
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "evidence" {
  bucket = aws_s3_bucket.evidence.id
  rule {
    bucket_key_enabled = false
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.evidence.arn
    }
  }
}

output "bucket_arn" {
  value      = aws_s3_bucket.evidence.arn
  depends_on = [aws_s3_bucket_policy.evidence, aws_s3_bucket_lifecycle_configuration.evidence, aws_s3_bucket_server_side_encryption_configuration.evidence]
}

output "key_arn" {
  value = aws_kms_key.evidence.arn
}
