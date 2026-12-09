terraform {
  required_version = ">= 1.12"

  required_providers {
    porkbun = {
      source  = "jianyuan/porkbun"
      version = "~> 0.4"
    }
  }
}
