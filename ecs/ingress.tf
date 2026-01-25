# ------------------------------------------------------------------------------
# Load Balancer Ingress Configuration
# ------------------------------------------------------------------------------

# Security group for ALB
resource "aws_security_group" "alb" {
  name        = "${var.environment}-ecs-alb-sg"
  description = "Security group for ECS ALB - Managed by Tofu"
  vpc_id      = aws_vpc.ecs.id

  tags = {
    Name = "${var.environment}-ecs-alb-sg"
  }
}

# Allow HTTPS ingress from allowed public IPs
resource "aws_security_group_rule" "alb_ingress_https" {
  type              = "ingress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = var.allowed_public_ingress_cidrs
  security_group_id = aws_security_group.alb.id

  description = "Allow HTTPS from allowed public IPs - Managed by Tofu"
}

# Allow egress to task security group on all ports
resource "aws_security_group_rule" "alb_egress_task_sg" {
  type                     = "egress"
  from_port                = 0
  to_port                  = 0
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.ecs_tasks.id
  security_group_id        = aws_security_group.alb.id

  description = "Allow egress to task security group - Managed by Tofu"
}

# Application Load Balancer
resource "aws_lb" "main" {
  name                       = "${var.environment}-ecs-alb"
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [aws_security_group.alb.id]
  subnets                    = aws_subnet.ecs_public[*].id
  drop_invalid_header_fields = true

  enable_http2 = true

  dynamic "access_logs" {
    for_each = var.enable_alb_access_logs ? [1] : []
    content {
      bucket  = aws_s3_bucket.ecs_resources[0].bucket
      enabled = true
    }
  }

  tags = {
    Name = "${var.environment}-ecs-alb"
  }
}

# ACM Certificate lookup for HTTPS
data "aws_acm_certificate" "domain" {
  domain      = var.domain_name
  types       = ["AMAZON_ISSUED"]
  most_recent = true
}

# HTTPS Listener (port 443)
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.main.arn
  port              = 443
  protocol          = "HTTPS"
  certificate_arn   = data.aws_acm_certificate.domain.arn
  ssl_policy        = "ELBSecurityPolicy-TLS-1-2-2017-01"

  default_action {
    type = "fixed-response"

    fixed_response {
      content_type = "text/plain"
      message_body = "No service configured"
      status_code  = "404"
    }
  }
}
