variable "mode" {
  type     = string
  nullable = false
  validation {
    condition     = contains(["S", "A"], var.mode)
    error_message = "Only S and A have networks."
  }
}

variable "zone" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[1-9][0-9]*[a-z]$", var.zone))
    error_message = "Use an approved regional availability zone."
  }
}

variable "leased_cidr" {
  type     = string
  nullable = false
  validation {
    condition = try(
      cidrsubnet(var.leased_cidr, 0, 0) == var.leased_cidr && endswith(var.leased_cidr, "/24") &&
      anytrue([for pool in ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"] :
        cidrcontains(pool, cidrhost(var.leased_cidr, 0))
      ]), false
    )
    error_message = "Reserve one aligned private IPv4 /24."
  }
}

variable "endpoint_services" {
  description = "Distinct regional PrivateLink endpoint services from the verified foundation."
  type        = map(string)
  nullable    = false
  validation {
    condition = (
      keys(var.endpoint_services) == tolist(["actions", "jobs", "supervised_model", "telemetry"]) &&
      length(distinct(values(var.endpoint_services))) == 4 &&
      alltrue([for service in var.endpoint_services :
        can(regex("^com[.]amazonaws[.]vpce[.]${substr(var.zone, 0, length(var.zone) - 1)}[.]vpce-svc-[0-9a-f]{17}$", service))
      ])
    )
    error_message = "Require only the four distinct approved service names in this zone's region."
  }
}

variable "tags" {
  type     = map(string)
  nullable = false
}
