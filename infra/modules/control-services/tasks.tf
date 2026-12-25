locals {
  log_group = "/${var.namespace}/control"
  repository = {
    for task in keys(var.image_digests) : task => "${var.namespace}/${task}"
  }
  common_environment = {
    MAX_CONCURRENT_RUNS = tostring(var.limits.max_concurrent_runs)
    LEASE_SECONDS       = tostring(var.limits.lease_seconds)
    RUN_SECONDS         = tostring(var.limits.run_seconds)
  }
  environment = {
    controller      = { LEDGER_TABLE = local.tables.ledger, INVENTORY_QUEUE = local.queue_name }
    monitor         = { INVENTORY_TABLE = local.tables.inventory, INVENTORY_QUEUE = local.queue_name }
    broker          = {}
    evidence_writer = { EVIDENCE_BUCKET_ARN = var.evidence_bucket_arn, EVIDENCE_KEY_ARN = var.evidence_key_arn }
  }
}

resource "aws_cloudwatch_log_group" "control" {
  name              = local.log_group
  retention_in_days = 90
  skip_destroy      = true
}

resource "aws_ecr_repository" "service" {
  for_each             = local.repository
  name                 = each.value
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false

  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_iam_role" "execution" {
  name = "${var.namespace}-task-execution"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = { "aws:SourceAccount" = var.account_id }
        ArnLike      = { "aws:SourceArn" = "arn:aws:ecs:${var.region}:${var.account_id}:*" }
      }
    }]
  })
}

resource "aws_iam_role_policy" "execution" {
  name = "image-pull-and-logs"
  role = aws_iam_role.execution.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["ecr:BatchGetImage", "ecr:BatchCheckLayerAvailability", "ecr:GetDownloadUrlForLayer"]
        Resource = [for repo in aws_ecr_repository.service : repo.arn]
      },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.control.arn}:*"
      }
    ]
  })
}

resource "aws_ecs_cluster" "control" {
  name = "${var.namespace}-control"
}

resource "aws_ecs_task_definition" "service" {
  for_each                 = var.image_digests
  family                   = "${var.namespace}-${each.key}"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  task_role_arn            = var.role_arns[each.key]
  execution_role_arn       = aws_iam_role.execution.arn
  container_definitions = jsonencode([{
    name                   = each.key
    image                  = "${var.account_id}.dkr.ecr.${var.region}.amazonaws.com/${local.repository[each.key]}@${each.value}"
    essential              = true
    user                   = "10001:10001"
    readonlyRootFilesystem = true
    linuxParameters        = { capabilities = { drop = ["ALL"] } }
    environment = [for name, value in merge(local.common_environment, local.environment[each.key]) :
      { name = name, value = value }
    ]
    portMappings = [for listener in values(local.listeners) :
      { containerPort = listener.port, protocol = "tcp" } if listener.task == each.key
    ]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = local.log_group
        awslogs-region        = var.region
        awslogs-stream-prefix = each.key
      }
    }
  }])
}

resource "aws_ecs_service" "control" {
  for_each        = var.image_digests
  name            = each.key
  cluster         = aws_ecs_cluster.control.id
  task_definition = aws_ecs_task_definition.service[each.key].arn
  launch_type     = "FARGATE"

  # No automatic launch before image promotion and independent qualification.
  desired_count          = 0
  enable_execute_command = false

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [var.service_security_group_id, aws_security_group.task[each.key].id]
    assign_public_ip = false
  }

  dynamic "load_balancer" {
    for_each = { for id, listener in local.listeners : id => listener if listener.task == each.key }
    content {
      target_group_arn = aws_lb_target_group.task[load_balancer.key].arn
      container_name   = each.key
      container_port   = load_balancer.value.port
    }
  }

  depends_on = [aws_lb_listener.private, aws_iam_role_policy.execution]
}

output "log_destination_arn" {
  value = aws_cloudwatch_log_group.control.arn
}
