variable "account_id" {
  description = "Approved dedicated AWS account. The live provider checks the caller against this ID."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Supply a 12-digit dedicated account ID."
  }
}

variable "region" {
  description = "Explicitly approved commercial AWS region for state and its encryption key."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^(af|ap|ca|eu|il|me|mx|sa|us)-[a-z]+-[1-9][0-9]*$", var.region))
    error_message = "Supply a commercial AWS region such as us-west-2."
  }
}

variable "initial_principal_arn" {
  description = "Trusted same-account role issuing scoped backend sessions. Rotate to the approved broker before retiring initial authority."
  type        = string
  nullable    = false

  validation {
    condition     = var.account_id == "" || can(regex("^arn:aws:iam::${var.account_id}:role/([a-zA-Z0-9+=,.@_-]+/)*[a-zA-Z0-9+=,.@_-]{1,64}$", var.initial_principal_arn))
    error_message = "Use a specific IAM role in the approved account."
  }
}

variable "backend_namespace" {
  description = "Stable name for the dedicated state bucket and backend roles."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.backend_namespace))
    error_message = "Use 3 to 32 lowercase letters, digits or hyphens, starting with a letter and ending in a letter or digit."
  }
}
