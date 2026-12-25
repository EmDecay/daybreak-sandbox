terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "account_id" {
  type     = string
  nullable = false
}

variable "region" {
  type     = string
  nullable = false
}

variable "namespace" {
  type     = string
  nullable = false
}

variable "control_cidr" {
  description = "Aligned RFC 1918 control pool, divided into two private and two NAT subnets."
  type        = string
  nullable    = false
  validation {
    condition = try(
      can(regex("/(1[6-9]|2[0-2])$", var.control_cidr)) &&
      cidrsubnet(var.control_cidr, 0, 0) == var.control_cidr &&
      anytrue([for pool in ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"] : cidrcontains(pool, var.control_cidr)]),
      false
    )
    error_message = "Supply an aligned private IPv4 control CIDR from /16 through /22."
  }
}

variable "zones" {
  type     = list(string)
  nullable = false
  validation {
    condition     = length(var.zones) == 2 && length(distinct(var.zones)) == 2 && alltrue([for zone in var.zones : can(regex("^${var.region}[a-z]$", zone))])
    error_message = "Supply exactly two different availability zones in the approved region."
  }
}

variable "evidence_bucket_arn" {
  type     = string
  nullable = false
  validation {
    condition     = can(regex("^arn:aws:s3:::[a-z0-9-]{3,63}$", var.evidence_bucket_arn))
    error_message = "Allow delivery only to one designated evidence bucket."
  }
}
