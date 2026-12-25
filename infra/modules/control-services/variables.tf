variable "account_id" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Supply the dedicated AWS account ID."
  }
}

variable "region" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^(af|ap|ca|eu|il|me|mx|sa|us)-[a-z]+-[1-9][0-9]*$", var.region))
    error_message = "Supply the approved commercial AWS region."
  }
}

variable "namespace" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.namespace))
    error_message = "Use 3 to 32 lowercase letters, numbers and hyphens."
  }
}

variable "vpc_id" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^vpc-[0-9a-f]{17}$", var.vpc_id))
    error_message = "Use the control VPC ID."
  }
}

variable "subnet_ids" {
  type     = list(string)
  nullable = false
  validation {
    condition = (
      length(distinct(var.subnet_ids)) >= 2 && length(distinct(var.subnet_ids)) == length(var.subnet_ids) &&
      alltrue([for id in var.subnet_ids : can(regex("^subnet-[0-9a-f]{17}$", id))])
    )
    error_message = "Choose distinct control service subnets in at least two zones."
  }
}

variable "service_security_group_id" {
  description = "Shared outbound TLS policy for regional service endpoints."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^sg-[0-9a-f]{17}$", var.service_security_group_id))
    error_message = "Supply the restricted service egress group."
  }
}

variable "role_arns" {
  type     = map(string)
  nullable = false
  validation {
    condition = (
      alltrue([for required in ["controller", "monitor", "security_stop", "evidence_writer", "deploy", "broker"] :
        contains(keys(var.role_arns), required)
      ]) &&
      length(distinct(values(var.role_arns))) == length(var.role_arns) &&
      alltrue([for arn in values(var.role_arns) : can(regex("^arn:aws:iam::${var.account_id}:role/[a-zA-Z0-9+=,.@_/-]+$", arn))])
    )
    error_message = "Supply distinct same-account control, monitoring, security, evidence, deployment and broker roles."
  }
}

variable "image_digests" {
  description = "Reviewed image digests in the dedicated account's private ECR namespace."
  type        = map(string)
  nullable    = false
  validation {
    condition = (
      toset(keys(var.image_digests)) == toset(["controller", "monitor", "broker", "evidence_writer"]) &&
      alltrue([for digest in values(var.image_digests) : can(regex("^sha256:[a-f0-9]{64}$", digest))])
    )
    error_message = "Pin every control service to an approved SHA-256 image digest."
  }
}

variable "limits" {
  type = object({
    max_concurrent_runs = number
    lease_seconds       = number
    run_seconds         = number
  })
  nullable = false
  validation {
    condition = try(
      alltrue([for limit in values(var.limits) : limit > 0 && limit == floor(limit)]) &&
      var.limits.lease_seconds <= 15 && var.limits.lease_seconds <= var.limits.run_seconds, false
    )
    error_message = "Set positive whole limits and a lease no longer than 15 seconds or the run."
  }
}

variable "evidence_bucket_arn" {
  type     = string
  nullable = false
  validation {
    condition     = var.evidence_bucket_arn == "arn:aws:s3:::${var.namespace}-evidence-${var.account_id}"
    error_message = "Use the evidence sink from this foundation."
  }
}

variable "evidence_key_arn" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^arn:aws:kms:${var.region}:${var.account_id}:key/[0-9a-f-]{36}$", var.evidence_key_arn))
    error_message = "Use the regional evidence key in the dedicated account."
  }
}
