locals {
  # Keep listener identities separate even when two audiences use the same broker.
  listeners = {
    supervised_model = { task = "broker", port = 8443 }
    actions          = { task = "broker", port = 8444 }
    jobs             = { task = "controller", port = 8445 }
    telemetry        = { task = "evidence_writer", port = 8446 }
  }
}

resource "aws_security_group" "listener" {
  for_each = local.listeners
  name     = "${var.namespace}-private-${each.key}"
  vpc_id   = var.vpc_id
}

resource "aws_security_group" "task" {
  for_each = var.image_digests
  name     = "${var.namespace}-task-${each.key}"
  vpc_id   = var.vpc_id
}

resource "aws_vpc_security_group_egress_rule" "forward" {
  for_each                     = local.listeners
  security_group_id            = aws_security_group.listener[each.key].id
  referenced_security_group_id = aws_security_group.task[each.value.task].id
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
}

resource "aws_vpc_security_group_ingress_rule" "receive" {
  for_each                     = local.listeners
  security_group_id            = aws_security_group.task[each.value.task].id
  referenced_security_group_id = aws_security_group.listener[each.key].id
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
}

resource "aws_lb" "private" {
  for_each           = local.listeners
  internal           = true
  load_balancer_type = "network"
  security_groups    = [aws_security_group.listener[each.key].id]
  subnets            = var.subnet_ids
  # No direct VPC ingress. Only accepted PrivateLink connections reach the
  # listener. End-to-end TLS and attempt identity belong to the receiving task.
  enforce_security_group_inbound_rules_on_private_link_traffic = "off"
  enable_cross_zone_load_balancing                             = true
  tags                                                         = { Name = "${var.namespace}-${each.key}" }
}

resource "aws_lb_target_group" "task" {
  for_each    = local.listeners
  vpc_id      = var.vpc_id
  port        = each.value.port
  protocol    = "TCP"
  target_type = "ip"
}

resource "aws_lb_listener" "private" {
  for_each          = local.listeners
  load_balancer_arn = aws_lb.private[each.key].arn
  protocol          = "TCP"
  port              = 443

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.task[each.key].arn
  }
}

resource "aws_vpc_endpoint_service" "run" {
  for_each                   = local.listeners
  acceptance_required        = true
  allowed_principals         = [var.role_arns["deploy"]]
  network_load_balancer_arns = [aws_lb.private[each.key].arn]
  tags                       = { Name = "${var.namespace}-${each.key}" }
  depends_on                 = [aws_lb_listener.private]
}

output "endpoint_services" {
  value = { for name, service in aws_vpc_endpoint_service.run : name => service.service_name }
}
