output "kms_key_id" {
  description = "KMS key ID used for SSM SecureString encryption"
  value       = aws_kms_key.demo.key_id
}

output "app_bucket" {
  description = "Application S3 bucket name"
  value       = aws_s3_bucket.app.bucket
}

output "config_param_name" {
  description = "SSM parameter path for app config"
  value       = aws_ssm_parameter.app_config.name
}

output "secret_param_name" {
  description = "SSM parameter path for app secret"
  value       = aws_ssm_parameter.app_secret.name
}
