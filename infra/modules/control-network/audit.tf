resource "aws_cloudwatch_log_group" "network" {
  name              = "/${var.namespace}/network"
  retention_in_days = 90
  skip_destroy      = true
}

resource "aws_cloudwatch_log_resource_policy" "queries" {
  policy_name = "${var.namespace}-resolver-queries"
  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "delivery.logs.amazonaws.com" }
      Action    = ["logs:CreateLogStream", "logs:PutLogEvents"]
      Resource  = "${aws_cloudwatch_log_group.network.arn}:log-stream:*"
      Condition = {
        StringEquals = { "aws:SourceAccount" = var.account_id }
        ArnLike      = { "aws:SourceArn" = "arn:aws:logs:${var.region}:${var.account_id}:*" }
      }
    }]
  })
}

resource "aws_route53_resolver_query_log_config" "control" {
  name            = "${var.namespace}-queries"
  destination_arn = aws_cloudwatch_log_group.network.arn
  depends_on      = [aws_cloudwatch_log_resource_policy.queries]
}

resource "aws_route53_resolver_query_log_config_association" "control" {
  resolver_query_log_config_id = aws_route53_resolver_query_log_config.control.id
  resource_id                  = aws_vpc.control.id
}

resource "aws_iam_role" "flows" {
  name = "${var.namespace}-network-logs"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "vpc-flow-logs.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = { "aws:SourceAccount" = var.account_id }
        ArnLike      = { "aws:SourceArn" = "arn:aws:ec2:${var.region}:${var.account_id}:vpc-flow-log/*" }
      }
    }]
  })
}

resource "aws_iam_role_policy" "flows" {
  name = "write-network-logs"
  role = aws_iam_role.flows.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogStreams"]
      Resource = [aws_cloudwatch_log_group.network.arn, "${aws_cloudwatch_log_group.network.arn}:*"]
    }]
  })
}

resource "aws_flow_log" "control" {
  vpc_id          = aws_vpc.control.id
  traffic_type    = "ALL"
  log_destination = aws_cloudwatch_log_group.network.arn
  iam_role_arn    = aws_iam_role.flows.arn
  depends_on      = [aws_iam_role_policy.flows]
}

output "flow_log_role_arn" {
  value      = aws_iam_role.flows.arn
  depends_on = [aws_iam_role_policy.flows]
}

output "resolver_log_config_id" {
  value = aws_route53_resolver_query_log_config.control.id
}

output "log_destination_arn" {
  value = "arn:aws:logs:${var.region}:${var.account_id}:log-group:${aws_cloudwatch_log_group.network.name}"
}
