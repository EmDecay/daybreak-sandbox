variable "hosts" {
  description = "Per-role subnet and security group from this attempt's network."
  type        = map(object({ subnet_id = string, security_group_id = string }))
  nullable    = false
  validation {
    condition = (
      keys(var.hosts) == tolist(["gateway", "target", "worker"]) &&
      length(distinct([for host in var.hosts : host.subnet_id])) == 3 &&
      length(distinct([for host in var.hosts : host.security_group_id])) == 3
    )
    error_message = "Each role requires a separate subnet and security group."
  }
}

variable "images" {
  description = "Prequalified, single-root EBS images from the verified foundation."
  type        = map(object({ ami_id = string, digest = string }))
  nullable    = false
  validation {
    condition = (
      keys(var.images) == tolist(["gateway", "target", "worker"]) &&
      length(distinct([for image in var.images : image.ami_id])) == 3 &&
      alltrue([for image in var.images :
        can(regex("^ami-[a-f0-9]{17}$", image.ami_id)) && can(regex("^[a-f0-9]{64}$", image.digest))
      ])
    )
    error_message = "Supply distinct pinned worker, target and gateway images with verified digests."
  }
}

variable "compute" {
  type     = object({ instance_type = string, root_gib = number })
  nullable = false
  validation {
    condition = (
      can(regex("^[a-z][a-z0-9-]*[.][0-9]*[a-z]+$", var.compute.instance_type)) &&
      var.compute.root_gib >= 1 && floor(var.compute.root_gib) == var.compute.root_gib
    )
    error_message = "An authorized instance type and positive whole GiB limit are required."
  }
}

variable "tags" {
  type     = map(string)
  nullable = false
}
