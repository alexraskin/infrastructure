terraform {
  required_version = ">= 1.12"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6"
    }
    porkbun = {
      source  = "jianyuan/porkbun"
      version = "~> 0.4"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      ManagedBy = "terraform"
      Project   = "infrastructure"
    }
  }
}

# Identity Center lives in us-west-2.
provider "aws" {
  alias  = "sso"
  region = "us-west-2"

  default_tags {
    tags = {
      ManagedBy = "terraform"
      Project   = "infrastructure"
    }
  }
}

# Static names rather than module.secrets: a provider can't be configured from a resource.
data "aws_ssm_parameter" "porkbun" {
  for_each = toset(["api_key", "secret_key"])

  name = "/infrastructure/porkbun/${each.key}"
}

provider "porkbun" {
  api_key    = data.aws_ssm_parameter.porkbun["api_key"].value
  secret_key = data.aws_ssm_parameter.porkbun["secret_key"].value
}
