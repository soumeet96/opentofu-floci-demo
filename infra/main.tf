# Minimal resources — chosen to showcase OpenTofu features, not to model a full app.

resource "aws_kms_key" "demo" {
  description = "${var.environment} demo key"

  tags = {
    Environment = var.environment
    ManagedBy   = "opentofu"
  }
}

resource "aws_s3_bucket" "app" {
  bucket = "demo-app-${var.environment}"

  tags = {
    Environment = var.environment
    ManagedBy   = "opentofu"
  }
}

# FEATURE: -exclude flag
#
# app_secret depends on app_config (references its name in the value).
# This dependency makes the -exclude demo concrete:
#
#   tofu plan -exclude=aws_ssm_parameter.app_secret
#   → OpenTofu skips app_secret. Done.
#
#   Terraform equivalent: manually -target every OTHER resource in the config.
#   With 50+ resources that becomes completely unmanageable.

resource "aws_ssm_parameter" "app_config" {
  name  = "/${var.environment}/app/config"
  type  = "String"
  value = "opentofu-demo-config"

  tags = {
    Environment = var.environment
    ManagedBy   = "opentofu"
  }
}

resource "aws_ssm_parameter" "app_secret" {
  name   = "/${var.environment}/app/secret"
  type   = "SecureString"
  key_id = aws_kms_key.demo.key_id

  # Deliberately references app_config to establish a dependency
  value = "secret-for-${aws_ssm_parameter.app_config.name}"

  tags = {
    Environment = var.environment
    ManagedBy   = "opentofu"
  }
}
