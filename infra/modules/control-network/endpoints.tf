resource "aws_security_group" "services" {
  name   = "${var.namespace}-private-services"
  vpc_id = aws_vpc.control.id
}

resource "aws_security_group" "endpoints" {
  name   = "${var.namespace}-private-endpoints"
  vpc_id = aws_vpc.control.id
}

resource "aws_vpc_security_group_ingress_rule" "from_services" {
  security_group_id            = aws_security_group.endpoints.id
  referenced_security_group_id = aws_security_group.services.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

resource "aws_vpc_security_group_egress_rule" "to_interfaces" {
  security_group_id            = aws_security_group.services.id
  referenced_security_group_id = aws_security_group.endpoints.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

resource "aws_vpc_security_group_egress_rule" "to_gateways" {
  for_each          = aws_vpc_endpoint.gateway
  security_group_id = aws_security_group.services.id
  prefix_list_id    = each.value.prefix_list_id
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

locals {
  pull_actions = ["ecr:GetAuthorizationToken", "ecr:BatchGetImage", "ecr:BatchCheckLayerAvailability", "ecr:GetDownloadUrlForLayer"]
  interfaces = {
    "ecr.api" = local.pull_actions
    "ecr.dkr" = local.pull_actions
    logs      = ["logs:CreateLogStream", "logs:PutLogEvents"]
    sts       = ["sts:GetCallerIdentity"]
    ec2       = ["ec2:DescribeInstances", "ec2:DescribeSubnets", "ec2:DescribeVpcEndpoints", "ec2:DescribeNetworkInterfaces", "ec2:DescribeNetworkAcls", "ec2:ReplaceNetworkAclAssociation", "ec2:TerminateInstances"]
    kms       = ["kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey"]
    sqs       = ["sqs:SendMessage", "sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"]
  }
}

resource "aws_vpc_endpoint" "api" {
  for_each            = local.interfaces
  vpc_id              = aws_vpc.control.id
  service_name        = "com.amazonaws.${var.region}.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [for subnet in aws_subnet.service : subnet.id]
  private_dns_enabled = true
  security_group_ids  = [aws_security_group.endpoints.id]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = "*"
      Action    = each.value
      Resource  = "*"
      Condition = { StringEquals = { "aws:PrincipalAccount" = var.account_id } }
    }]
  })
}

resource "aws_vpc_endpoint" "gateway" {
  for_each          = toset(["s3", "dynamodb"])
  vpc_id            = aws_vpc.control.id
  service_name      = "com.amazonaws.${var.region}.${each.key}"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [for table in aws_route_table.private : table.id]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = each.key == "s3" ? [
      {
        Effect    = "Allow"
        Principal = "*"
        Action    = ["s3:GetObject"]
        Resource  = "arn:aws:s3:::prod-${var.region}-starport-layer-bucket/*"
      },
      {
        Effect    = "Allow"
        Principal = "*"
        Action    = ["s3:PutObject"]
        Resource  = "${var.evidence_bucket_arn}/*"
      }
      ] : [{
        Effect    = "Allow"
        Principal = "*"
        Action    = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:UpdateItem", "dynamodb:Query", "dynamodb:Scan", "dynamodb:ConditionCheckItem"]
        Resource  = "arn:aws:dynamodb:${var.region}:${var.account_id}:table/${var.namespace}-*"
    }]
  })
}
