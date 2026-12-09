locals {
  fastmail_us_mx = { mx1 = [10, "us1-smtp.messagingengine.com"], mx2 = [20, "us2-smtp.messagingengine.com"] }
}

module "porkbun" {
  source = "../modules/porkbun-domain"

  domain = var.porkbun_domain

  records = merge(
    {
      apex     = { type = "ALIAS", content = "uixie.porkbun.com" }
      wildcard = { subdomain = "*", type = "CNAME", content = "uixie.porkbun.com" }
      dkim1    = { subdomain = "fm1._domainkey", type = "CNAME", content = "fm1.${var.porkbun_domain}.dkim.fmhosted.com" }
      dkim2    = { subdomain = "fm2._domainkey", type = "CNAME", content = "fm2.${var.porkbun_domain}.dkim.fmhosted.com" }
      dkim3    = { subdomain = "fm3._domainkey", type = "CNAME", content = "fm3.${var.porkbun_domain}.dkim.fmhosted.com" }
      spf      = { type = "TXT", content = "v=spf1 include:spf.messagingengine.com ?all" }
    },
    { for k, mx in local.fastmail_us_mx : k => { type = "MX", priority = mx[0], content = mx[1] } },
  )

  url_forwards = {
    root = { location = "https://alexraskin.com", type = "permanent", include_path = true, wildcard = true }
  }
}
