# FEATURE: Static Evaluation (OpenTofu 1.8+)
#
# Terraform throws: "Variables may not be used here."
# for any variable reference inside a backend {} block.
#
# Terraform workaround (what teams actually do):
#   tofu init \
#     -backend-config="region=us-east-1" \
#     -backend-config="bucket=opentofu-demo-state"
#   ...repeated in every CI pipeline, wrapper script, and onboarding doc.
#
# OpenTofu evaluates var.* at init time, keeping config DRY.

terraform {
  backend "s3" {
    bucket = var.state_bucket # "Variables may not be used here." on Terraform
    key    = "demo/terraform.tfstate"
    region = var.region # "Variables may not be used here." on Terraform

    endpoints = {
      s3 = "http://localhost:4566"
    }

    # Required for Floci (local AWS emulator)
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_requesting_account_id  = true
    use_path_style              = true
    access_key                  = "mock"
    secret_key                  = "mock"
  }
}
