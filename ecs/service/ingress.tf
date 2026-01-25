# ------------------------------------------------------------------------------
# Service Load Balancer Ingress Configuration
# ------------------------------------------------------------------------------

# Target Group for each mandatory container
resource "aws_lb_target_group" "container" {
  for_each = local.backend_containers

  name        = "${var.environment}-${var.task_name}-${each.key}"
  port        = each.value.portMappings[0].containerPort
  protocol    = "HTTP" # TODO: enable HTTPS on backend services
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    enabled             = true
    healthy_threshold   = each.value.healthCheck.retries
    unhealthy_threshold = each.value.healthCheck.retries + 3
    timeout             = each.value.healthCheck.timeout
    interval            = each.value.healthCheck.interval
    path                = "/" #"/${split("/", each.value.healthCheck.command[1])[3]}"
    protocol            = "HTTP"
    matcher             = "200-399"
  }

  tags = {
    Name = "${var.environment}-${var.task_name}-${each.key}"
  }
}

# Listener Rule for each mandatory container
resource "aws_lb_listener_rule" "container" {
  for_each = local.backend_containers

  listener_arn = var.lb_listener_arn

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.container[each.key].arn
  }

  condition {
    host_header {
      values = ["${each.key}.${var.domain_name}"]
    }
  }

  tags = {
    Name = "${var.environment}-${var.task_name}-${each.key}"
  }
}

# Output the target group ARNs for service attachment
output "target_group_arns" {
  description = "Map of container names to their target group ARNs"
  value = {
    for name, tg in aws_lb_target_group.container : name => tg.arn
  }
}