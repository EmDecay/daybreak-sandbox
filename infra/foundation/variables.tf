variable "account_id" {
  description = "The dedicated account approved for this foundation."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Supply a 12-digit dedicated account ID."
  }
}

variable "region" {
  description = "Approved commercial AWS region. Verify service availability before provisioning."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^(af|ap|ca|eu|il|me|mx|sa|us)-[a-z]+-[1-9][0-9]*$", var.region))
    error_message = "Supply a commercial AWS region such as us-west-2."
  }
}

variable "namespace" {
  description = "Dedicated resource prefix and emergency inventory tag."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.namespace))
    error_message = "Use 3 to 32 lowercase letters, digits or hyphens, starting with a letter and ending in a letter or digit."
  }
}

variable "federation" {
  description = "Public SAML metadata and distinct group attributes for the identity module."
  type        = object({ metadata = string, groups = map(string) })
  nullable    = false
}

variable "zones" {
  description = "Two approved availability zones shared by services and isolated runs."
  type        = list(string)
  nullable    = false
}

variable "control_cidr" {
  description = "Dedicated private address pool for trusted services and public NAT subnets."
  type        = string
  nullable    = false
}

variable "run_pool_cidr" {
  description = "Reserved pool of /24 attempt leases. Exclude the control VPC and any other registered networks."
  type        = string
  nullable    = false
  validation {
    condition = try(
      can(regex("/(1[6-9]|2[0-2])$", var.run_pool_cidr)) &&
      cidrsubnet(var.run_pool_cidr, 0, 0) == var.run_pool_cidr &&
      anytrue([for pool in ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"] : cidrcontains(pool, var.run_pool_cidr)]) &&
      !cidrcontains(var.control_cidr, var.run_pool_cidr) && !cidrcontains(var.run_pool_cidr, var.control_cidr),
      false
    )
    error_message = "Supply a separate, non-overlapping RFC 1918 run pool from /16 through /22."
  }
}

variable "limits" {
  description = "Explicit approved limits. Initial capacity is two. Higher limits require the extension drill and sufficient /24 leases."
  type = object({
    max_concurrent_runs = number
    lease_seconds       = number
    run_seconds         = number
  })
  nullable = false
  validation {
    condition = try(
      var.limits.max_concurrent_runs > 0 &&
      floor(var.limits.max_concurrent_runs) == var.limits.max_concurrent_runs &&
      var.limits.max_concurrent_runs <= pow(2, 24 - tonumber(split("/", var.run_pool_cidr)[1])),
      false
    )
    error_message = "Capacity must be a positive whole number within the available /24 leases."
  }
}

variable "retention_days" {
  description = "Privacy-approved evidence retention, including protected noncurrent versions."
  type        = number
  nullable    = false
}

variable "image_digests" {
  description = "Pinned ECR SHA-256 digests for the trusted control services."
  type        = map(string)
  nullable    = false
}

variable "trust_roots" {
  description = "Public trust root digests verified by the publisher. No secret material."
  type        = map(string)
  nullable    = false
  validation {
    condition     = length(var.trust_roots) > 0 && alltrue([for digest in values(var.trust_roots) : can(regex("^[0-9a-f]{64}$", digest))])
    error_message = "Require at least one approved SHA-256 trust root digest."
  }
}

variable "images" {
  description = "Signed image inventory for isolated workers, targets and gateways."
  type        = map(object({ ami_id = string, digest = string }))
  nullable    = false
  validation {
    condition = (
      toset(keys(var.images)) == toset(["worker", "target", "gateway"]) &&
      length(distinct([for image in values(var.images) : image.ami_id])) == 3 &&
      alltrue([for image in values(var.images) : can(regex("^ami-[0-9a-f]{17}$", image.ami_id)) && can(regex("^[0-9a-f]{64}$", image.digest))])
    )
    error_message = "Pin worker, target and gateway images by distinct AMI ID and approved SHA-256 digest."
  }
}
