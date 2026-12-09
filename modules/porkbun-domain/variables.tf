variable "domain" {
  description = "Domain registered at Porkbun, with API access turned on for it"
  type        = string
}

variable "records" {
  description = "Key => one record. subdomain is the label only (null for the apex, \"*\" for the wildcard); one entry per value."
  type = map(object({
    subdomain = optional(string)
    type      = string
    content   = string
    ttl       = optional(number, 600)
    priority  = optional(number)
    notes     = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([for r in var.records : contains(
      ["A", "MX", "CNAME", "ALIAS", "TXT", "NS", "AAAA", "SRV", "TLSA", "CAA", "HTTPS", "SVCB"], r.type
    )])
    error_message = "type must be one Porkbun accepts: A, MX, CNAME, ALIAS, TXT, NS, AAAA, SRV, TLSA, CAA, HTTPS, SVCB."
  }

  validation {
    condition     = alltrue([for r in var.records : r.ttl >= 600])
    error_message = "Porkbun's minimum TTL is 600."
  }
}

variable "auto_renew" {
  description = "Renew the registration automatically"
  type        = bool
  default     = true
}

variable "url_forwards" {
  description = "Key => URL forward. Every field forces replacement."
  type = map(object({
    subdomain     = optional(string)
    location      = string
    type          = optional(string, "permanent")
    redirect_type = optional(string)
    include_path  = optional(bool, false)
    wildcard      = optional(bool, false)
  }))
  default = {}

  validation {
    condition     = alltrue([for f in var.url_forwards : contains(["permanent", "temporary", "masked"], f.type)])
    error_message = "type must be permanent, temporary or masked."
  }
}
