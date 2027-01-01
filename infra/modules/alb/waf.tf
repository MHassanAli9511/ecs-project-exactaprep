# Configuration for AWS WAF Web ACL associated with the ALB
resource "aws_wafv2_web_acl" "waf" {
  name        = "exactaprep-${var.env}-waf"
  description = "Web application protection for ExactaPrep"
  scope       = "REGIONAL"
  # checkov:skip=CKV2_AWS_31:CloudWatch metrics and sampled requests provide sufficient monitoring for this temporary portfolio project.
  default_action {
    allow {}
  }

  # AWS Managed Rules - Common Rule Set
  rule {
    name     = "AWSCommonRuleSet"
    priority = 1

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"

      }


    }
    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "CommonRuleSet"
      sampled_requests_enabled   = true
    }
  }

  # AWS Managed Rules - Known Bad Inputs Rule Set
  rule {
    name     = "AWSKnownBadInputsRuleSet"
    priority = 2

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "KnownBadInputsRuleSet"
      sampled_requests_enabled   = true
    }
  }



  # •	Web ACL visibility configuration
  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "exactaprep-${var.env}-waf"
    sampled_requests_enabled   = true
  }
}

# Association of WAF Web ACL with the ALB
resource "aws_wafv2_web_acl_association" "alb" {
  resource_arn = aws_alb.alb.arn
  web_acl_arn  = aws_wafv2_web_acl.waf.arn
}