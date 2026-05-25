---
name: opentofu-floci-demo-design
description: Design spec for OpenTofu feature showcase demo using Floci local AWS emulator
metadata:
  type: project
---

# OpenTofu + Floci Demo — Design Spec

## Goal
A standalone, runnable demo project that proves three OpenTofu-only features with HCL that errors on open-source Terraform. Targeted at LinkedIn audience with Terraform background.

## Features Demonstrated
1. **State encryption** (`encryption.tf`) — AES-GCM via PBKDF2 passphrase. Terraform OSS has none.
2. **Static evaluation** (`backend.tf`) — `var.region` and `var.state_bucket` in `backend {}` block. Terraform errors.
3. **`-exclude` flag** (`make demo-exclude`) — inverse of `-target`. Not in Terraform CLI.

## What Was Ruled Out
- Ephemeral resources — Terraform 1.10 added this. No longer unique.
- S3 locking without DynamoDB (`use_lockfile`) — Terraform 1.10 added this. No longer unique.

## Stack
- **OpenTofu ≥ 1.8**
- **Floci** (`floci/floci:latest`) at `localhost:4566` — free local AWS emulator
- **AWS provider ~5.0** — pointed at Floci endpoints

## Resources Provisioned
- `aws_kms_key.demo` — KMS key (used by SSM SecureString)
- `aws_s3_bucket.app` — app bucket (separate from state bucket)
- `aws_ssm_parameter.app_config` — base config param
- `aws_ssm_parameter.app_secret` — depends on `app_config`, used in `-exclude` demo

## Project Structure
```
opentofu-floci-demo/
├── docker-compose.yml
├── Makefile
├── README.md
└── infra/
    ├── backend.tf        # static eval feature
    ├── encryption.tf     # state encryption feature
    ├── providers.tf      # AWS provider → Floci
    ├── main.tf           # KMS, S3, SSM resources
    ├── variables.tf
    ├── outputs.tf
    └── terraform.tfvars
```
