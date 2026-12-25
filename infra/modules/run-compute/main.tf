resource "aws_instance" "host" {
  for_each = var.images

  ami                         = each.value.ami_id
  instance_type               = var.compute.instance_type
  subnet_id                   = var.hosts[each.key].subnet_id
  vpc_security_group_ids      = [var.hosts[each.key].security_group_id]
  associate_public_ip_address = false
  tags                        = merge(var.tags, { Role = each.key, ImageDigest = each.value.digest })
  volume_tags                 = merge(var.tags, { Role = each.key })

  # AWS reports the profile and inherited volumes only after launch. Keep the
  # network closed and reject the inventory if a host has additional authority.
  lifecycle {
    postcondition {
      condition     = (self.iam_instance_profile == null || self.iam_instance_profile == "") && length(self.ebs_block_device) == 0
      error_message = "Unexpected instance profile or extra EBS volume. Isolate and reconcile this attempt."
    }
  }

  metadata_options {
    http_endpoint          = "disabled"
    http_protocol_ipv6     = "disabled"
    http_tokens            = "required"
    instance_metadata_tags = "disabled"
  }

  root_block_device {
    volume_size           = var.compute.root_gib
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }
}

output "inventory" {
  value = {
    for role, host in aws_instance.host : role => {
      instance_id  = host.id
      volume_id    = one(host.root_block_device).volume_id
      interface_id = host.primary_network_interface_id
    }
  }
}
