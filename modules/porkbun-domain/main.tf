resource "porkbun_dns_record" "this" {
  for_each = var.records

  domain    = var.domain
  subdomain = each.value.subdomain
  type      = each.value.type
  content   = each.value.content
  ttl       = each.value.ttl
  priority  = each.value.priority
  notes     = each.value.notes
}

resource "porkbun_domain_auto_renew_setting" "this" {
  domain     = var.domain
  auto_renew = var.auto_renew
}

resource "porkbun_url_forward" "this" {
  for_each = var.url_forwards

  domain        = var.domain
  subdomain     = each.value.subdomain
  location      = each.value.location
  type          = each.value.type
  redirect_type = each.value.redirect_type
  include_path  = each.value.include_path
  wildcard      = each.value.wildcard
}
