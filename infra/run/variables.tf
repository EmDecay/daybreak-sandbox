variable "account_id" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id)) && var.account_id == var.foundation.account_id
    error_message = "The approved account must match the authenticated foundation."
  }
}

variable "region" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^(af|ap|ca|eu|il|me|mx|sa|us)-[a-z]+-[1-9][0-9]*$", var.region)) && var.region == var.foundation.region
    error_message = "Use the region of the authenticated foundation."
  }
}

variable "foundation" {
  description = "Minimal run_contract received from the trusted foundation publisher, never remote state."
  type = object({
    namespace              = string
    account_id             = string
    region                 = string
    allowed_zones          = list(string)
    run_pool_cidr          = string
    endpoint_services      = map(string)
    trust_roots            = map(string)
    images                 = map(object({ ami_id = string, digest = string }))
    log_destination_arn    = string
    flow_log_role_arn      = string
    resolver_log_config_id = string
  })
  nullable = false
  validation {
    condition = (
      can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.foundation.namespace)) &&
      length(var.foundation.trust_roots) > 0 &&
      alltrue([for digest in values(var.foundation.trust_roots) : can(regex("^[a-f0-9]{64}$", digest))]) &&
      var.foundation.log_destination_arn == "arn:aws:logs:${var.foundation.region}:${var.foundation.account_id}:log-group:/${var.foundation.namespace}/network" &&
      var.foundation.flow_log_role_arn == "arn:aws:iam::${var.foundation.account_id}:role/${var.foundation.namespace}-network-logs" &&
      can(regex("^rqlc-[a-z0-9-]+$", var.foundation.resolver_log_config_id)) &&
      can(regex("/(1[6-9]|2[0-2])$", var.foundation.run_pool_cidr)) &&
      try(cidrsubnet(var.foundation.run_pool_cidr, 0, 0) == var.foundation.run_pool_cidr, false)
    )
    error_message = "Missing namespace, trust material, regional log group or canonical run pool."
  }
}

variable "verified_foundation_sha256" {
  description = "Pin from independent signature verification over jsonencode(foundation). A caller-supplied hash alone cannot establish provenance."
  type        = string
  nullable    = false
  validation {
    condition     = var.verified_foundation_sha256 == sha256(jsonencode(var.foundation))
    error_message = "The foundation contract differs from the independently verified digest."
  }
}

variable "run_id" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$", var.run_id))
    error_message = "Run ID must be a lowercase UUID."
  }
}

variable "attempt_id" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$", var.attempt_id)) && var.attempt_id != var.run_id
    error_message = "Attempt ID must be its own lowercase UUID."
  }
}

variable "mode" {
  type     = string
  nullable = false
  validation {
    condition     = contains(["S", "A"], var.mode)
    error_message = "Only supervised and autonomous attempts have a run VPC."
  }
}

variable "owner_ref" {
  description = "Opaque reference to the named operator, never a name or email address."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,127}$", var.owner_ref))
    error_message = "Supply the approved owner reference."
  }
}

variable "target_profile" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,127}$", var.target_profile))
    error_message = "Supply the authorized target profile reference."
  }
}

variable "policy_digest" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^[a-f0-9]{64}$", var.policy_digest))
    error_message = "The current approved policy digest is required."
  }
}

variable "worker_image_digest" {
  description = "Worker image digest in the separately authorized scope."
  type        = string
  nullable    = false
  validation {
    condition     = try(var.worker_image_digest == var.foundation.images.worker.digest, false)
    error_message = "The worker image must match the scope."
  }
}

variable "expires" {
  description = "UTC scope expiry. The controller must recheck this before activation and throughout the attempt."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$", var.expires)) && can(timecmp(var.expires, var.expires))
    error_message = "Expiry must be a valid UTC second."
  }
}

variable "zone" {
  type     = string
  nullable = false
  validation {
    condition     = contains(var.foundation.allowed_zones, var.zone) && can(regex("^${var.foundation.region}[a-z]$", var.zone))
    error_message = "Select a foundation-approved availability zone."
  }
}

variable "leased_cidr" {
  description = "Canonical /24 reserved exclusively by the admission ledger until verified cleanup."
  type        = string
  nullable    = false
  validation {
    condition     = try(cidrcontains(var.foundation.run_pool_cidr, cidrhost(var.leased_cidr, 0)), false)
    error_message = "The reservation is outside the approved run pool."
  }
}

variable "compute" {
  description = "Authorized instance class and per-host root volume size. One VM per worker, target and gateway."
  type        = object({ instance_type = string, root_gib = number })
  nullable    = false
}
