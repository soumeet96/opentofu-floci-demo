terraform {
  required_version = ">= 1.8.0"
  required_providers {
    aws = {
      source  = "registry.opentofu.org/hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region     = var.region
  access_key = "mock"
  secret_key = "mock"

  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  # Route all AWS API calls to Floci running on localhost
  endpoints {
    s3  = "http://localhost:4566"
    kms = "http://localhost:4566"
    ssm = "http://localhost:4566"
  }
}
