data "aws_route53_zone" "selected" {
  name         = var.zone_name
  private_zone = false
}

resource "aws_route53_record" "tm_exactaprep_record" {
  zone_id = data.aws_route53_zone.selected.zone_id
  name    = var.record_name
  type    = "A"
  alias {
    name                   = var.alias_name
    zone_id                = var.alb_zone_id
    evaluate_target_health = true
  }
}