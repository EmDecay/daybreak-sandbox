locals {
  queue_name = "${var.namespace}-inventory-updates"
  queue_arn  = "arn:aws:sqs:${var.region}:${var.account_id}:${local.queue_name}"
}

# Only the independent monitor can turn a proposed update into a protected
# inventory record. Queue delivery is not the acknowledgment needed to admit.
resource "aws_sqs_queue" "inventory" {
  name                    = local.queue_name
  sqs_managed_sse_enabled = true
}

resource "aws_iam_role_policy" "inventory" {
  name = "reconcile-inventory"
  role = basename(var.role_arns["monitor"])
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["sqs:ReceiveMessage", "sqs:GetQueueAttributes", "sqs:DeleteMessage"]
        Resource = local.queue_arn
      },
      {
        Effect   = "Allow"
        Action   = ["dynamodb:PutItem", "dynamodb:UpdateItem"]
        Resource = local.table_arns.inventory
      }
    ]
  })
}

resource "aws_sns_topic" "operations" {
  name = "${var.namespace}-control-alarms"
}

resource "aws_cloudwatch_metric_alarm" "inventory_backlog" {
  alarm_name          = "${var.namespace}-inventory-backlog"
  alarm_description   = "Unconfirmed inventory updates require admission to remain closed."
  namespace           = "AWS/SQS"
  metric_name         = "ApproximateAgeOfOldestMessage"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = var.limits.lease_seconds
  evaluation_periods  = 1
  period              = 60
  statistic           = "Maximum"
  treat_missing_data  = "missing"
  dimensions          = { QueueName = aws_sqs_queue.inventory.name }
  alarm_actions       = [aws_sns_topic.operations.arn]
}
