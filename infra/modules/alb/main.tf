resource "aws_alb" "alb" {
  name                       = "exactaprep-${var.env}-alb"
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = var.security_groups
  subnets                    = var.subnets
  drop_invalid_header_fields = true

  # checkov:skip=CKV_AWS_150:Temporary portfolio infrastructure designed to be destroyed upon project completion.
  # checkov:skip=CKV2_AWS_76:ALB is associated with WAF containing AWSManagedRulesKnownBadInputsRuleSet for Log4j protection.
  enable_deletion_protection = false

  tags = {
    Name = "exactaprep-${var.env}-alb"
  }
  # checkov:skip=CKV_AWS_91:ALB access logging deferred due to temporary project scope and additional complexity.
}

# Target Group for ALB
resource "aws_alb_target_group" "tg" {
  name        = "exactaprep-${var.env}-tg"
  target_type = "ip"
  port        = 8000
  protocol    = "HTTP"
  vpc_id      = var.vpc_id

  health_check {
    path                = "/health"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    matcher             = "200"
  }

  tags = {
    Name = "exactaprep-${var.env}-tg"
  }
}


# data source for ACM certificate
data "aws_acm_certificate" "cert" {
  domain   = var.domain_name
  statuses = ["ISSUED"]
}


# Listener for ALB
resource "aws_alb_listener" "listener" {
  load_balancer_arn = aws_alb.alb.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = data.aws_acm_certificate.cert.arn


  default_action {
    type             = "forward"
    target_group_arn = aws_alb_target_group.tg.arn
  }
}

# Listener for HTTP to HTTPS redirection
resource "aws_alb_listener" "listener_http" {
  load_balancer_arn = aws_alb.alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      protocol    = "HTTPS"
      port        = "443"
      status_code = "HTTP_301"
    }
  }
}