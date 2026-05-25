variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev / staging / prod)"
  type        = string
  default     = "dev"
}

variable "state_bucket" {
  description = "S3 bucket name for remote state"
  type        = string
  default     = "opentofu-demo-state"
}

variable "state_passphrase" {
  description = "Passphrase used to derive the AES-GCM state encryption key"
  type        = string
  sensitive   = true
  default     = "demo-passphrase-change-in-prod"
}
