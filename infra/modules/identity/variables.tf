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

variable "federation" {
  description = "Approved public SAML metadata and signed group attributes. Never supply private keys."
  type = object({
    metadata = string
    groups   = map(string)
  })
  nullable = false

  validation {
    condition = (
      can(regex("<([[:alnum:]]+:)?EntityDescriptor[ >]", var.federation.metadata)) &&
      !strcontains(var.federation.metadata, "PRIVATE KEY") &&
      toset(keys(var.federation.groups)) == toset(["analyst", "security_stop", "evidence_reader", "build", "deploy"]) &&
      length(distinct(values(var.federation.groups))) == 5 &&
      alltrue([for group in values(var.federation.groups) : can(regex("^[a-zA-Z0-9_+=,.@/-]{1,128}$", group))])
    )
    error_message = "Provide public IdP metadata and distinct, named analyst, security_stop, evidence_reader, build and deploy groups. No worker or wildcard grants."
  }
}
