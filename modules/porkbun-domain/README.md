# porkbun-domain

DNS records, URL forwards and the auto-renew setting for one domain registered at Porkbun,
which also serves its DNS. `00-global` calls it per domain, with the provider
configured from the `porkbun/` SSM group.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.12 |
| <a name="requirement_porkbun"></a> [porkbun](#requirement\_porkbun) | ~> 0.4 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_porkbun"></a> [porkbun](#provider\_porkbun) | ~> 0.4 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [porkbun_dns_record.this](https://registry.terraform.io/providers/jianyuan/porkbun/latest/docs/resources/dns_record) | resource |
| [porkbun_domain_auto_renew_setting.this](https://registry.terraform.io/providers/jianyuan/porkbun/latest/docs/resources/domain_auto_renew_setting) | resource |
| [porkbun_url_forward.this](https://registry.terraform.io/providers/jianyuan/porkbun/latest/docs/resources/url_forward) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_auto_renew"></a> [auto\_renew](#input\_auto\_renew) | Renew the registration automatically | `bool` | `true` | no |
| <a name="input_domain"></a> [domain](#input\_domain) | Domain registered at Porkbun, with API access turned on for it | `string` | n/a | yes |
| <a name="input_records"></a> [records](#input\_records) | Key => one record. subdomain is the label only (null for the apex, "*" for the wildcard); one entry per value. | <pre>map(object({<br/>    subdomain = optional(string)<br/>    type      = string<br/>    content   = string<br/>    ttl       = optional(number, 600)<br/>    priority  = optional(number)<br/>    notes     = optional(string)<br/>  }))</pre> | `{}` | no |
| <a name="input_url_forwards"></a> [url\_forwards](#input\_url\_forwards) | Key => URL forward. Every field forces replacement. | <pre>map(object({<br/>    subdomain     = optional(string)<br/>    location      = string<br/>    type          = optional(string, "permanent")<br/>    redirect_type = optional(string)<br/>    include_path  = optional(bool, false)<br/>    wildcard      = optional(bool, false)<br/>  }))</pre> | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_record_ids"></a> [record\_ids](#output\_record\_ids) | Record key => Porkbun record id |
| <a name="output_url_forward_ids"></a> [url\_forward\_ids](#output\_url\_forward\_ids) | Forward key => Porkbun URL forward id |
<!-- END_TF_DOCS -->
