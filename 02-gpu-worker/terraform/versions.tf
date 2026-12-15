terraform {
  backend "s3" {
    bucket       = "alexraskin-tfstate"
    key          = "infrastructure/gpu-worker/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
terraform {
  required_version = ">= 1.12"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6"
    }
  }
}
