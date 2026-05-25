# FEATURE: Native State Encryption (OpenTofu 1.7+)
#
# Open-source Terraform has zero native state encryption.
# HashiCorp's "Hold Your Own Key" (HYOK) requires HCP Terraform — the paid cloud product.
#
# This single block encrypts both state and plan files with AES-256-GCM
# before they are written to disk or uploaded to S3.
# The passphrase is sourced via var.state_passphrase (static evaluation again).
#
# To use AWS KMS instead of a passphrase, replace key_provider with:
#   key_provider "aws_kms" "main" {
#     kms_key_id = "arn:aws:kms:..."
#     region     = var.region
#   }

terraform {
  encryption {
    key_provider "pbkdf2" "local_key" {
      passphrase    = var.state_passphrase
      key_length    = 32
      iterations    = 600000
      salt_length   = 32
      hash_function = "sha512"
    }

    method "aes_gcm" "default" {
      keys = key_provider.pbkdf2.local_key
    }

    state {
      method = method.aes_gcm.default
    }

    plan {
      method = method.aes_gcm.default
    }
  }
}
