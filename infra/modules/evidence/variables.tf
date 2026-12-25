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

variable "retention_days" {
  description = "Privacy-approved hold period for redacted records. Confirm the proposed 90 days before use."
  type        = number
  nullable    = false
  validation {
    condition     = var.retention_days >= 1 && var.retention_days <= 36500 && var.retention_days == floor(var.retention_days)
    error_message = "Set an approved, positive whole number of retention days, at most 36500."
  }
}

variable "writer_role_arn" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^arn:aws:iam::${var.account_id}:role/[a-zA-Z0-9+=,.@_/-]+$", var.writer_role_arn))
    error_message = "The receiver must use a dedicated role in this account."
  }
}

variable "reader_role_arn" {
  type     = string
  nullable = false
  validation {
    condition = (
      var.writer_role_arn != var.reader_role_arn &&
      can(regex("^arn:aws:iam::${var.account_id}:role/[a-zA-Z0-9+=,.@_/-]+$", var.reader_role_arn))
    )
    error_message = "The evidence reader must use a separate role in this account."
  }
}
