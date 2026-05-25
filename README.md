# OpenTofu + Floci Demo

> **Disclaimer:** This project uses [OpenTofu](https://opentofu.org) and [Floci](https://github.com/floci-io/floci) as tools. It is not affiliated with, endorsed by, or officially associated with either project. All trademarks belong to their respective owners.

Three `.tf` configs that **error on open-source Terraform** and work fine on OpenTofu.

Runs entirely locally via [Floci](https://github.com/floci-io/floci) — a free, open-source AWS emulator. No cloud account. No API tokens. No cost.

---

## Why OpenTofu?

OpenTofu is the community fork of Terraform (Linux Foundation, MPL 2.0). The HCL syntax is the same. Most `.tf` files are interchangeable. But once you reach for these three features, the files are **no longer Terraform-compatible** — and that's the point.

> HashiCorp moved Terraform to a Business Source License (BUSL) in 2023. OpenTofu stays open-source forever under MPL 2.0, governed by the community under the Linux Foundation.

---

## Feature 1 — Native State Encryption

**File:** `infra/encryption.tf`

Terraform open-source has **no** native state encryption. HashiCorp's "Hold Your Own Key" (HYOK) requires HCP Terraform — their paid cloud product.

OpenTofu ships it out of the box.

```hcl
# infra/encryption.tf
terraform {
  encryption {
    key_provider "pbkdf2" "local_key" {
      passphrase = var.state_passphrase   # sourced via static eval (see Feature 2)
      key_length    = 32
      iterations    = 600000
      hash_function = "sha512"
    }
    method "aes_gcm" "default" {
      keys = key_provider.pbkdf2.local_key
    }
    state { method = method.aes_gcm.default }
    plan  { method = method.aes_gcm.default }
  }
}
```

**What this does:** Every `tofu apply` writes AES-256-GCM encrypted state to S3. If someone gets your state bucket, they get ciphertext. Run `make demo-encrypt` to see it.

**Terraform equivalent:** Not possible without paying for HCP Terraform.

**KMS upgrade path:** Swap `key_provider "pbkdf2"` for `key_provider "aws_kms"` and point it at a real KMS key — same config structure, zero code change.

---

## Feature 2 — Variables in Backend & Encryption Blocks (Static Evaluation)

**File:** `infra/backend.tf`

Terraform throws `Error: Variables not allowed` for any `var.*` reference inside a `backend {}` block. Teams work around this with `-backend-config` CLI flags, wrapper scripts, and Terragrunt. OpenTofu 1.8 solves it natively.

```hcl
# infra/backend.tf — paste this into Terraform and run terraform init. It errors.
terraform {
  backend "s3" {
    bucket = var.state_bucket  # Error: Variables not allowed  (Terraform)
    key    = "demo/terraform.tfstate"
    region = var.region        # Error: Variables not allowed  (Terraform)
    ...
  }
}
```

**Terraform workaround teams actually use:**
```sh
terraform init \
  -backend-config="region=us-east-1" \
  -backend-config="bucket=my-state-bucket" \
  -backend-config="key=demo/terraform.tfstate"
# Repeated in every CI pipeline, wrapper script, and onboarding doc.
```

**OpenTofu:** Define once in `terraform.tfvars`. Used everywhere — including init-time blocks.

```sh
tofu init -var-file=terraform.tfvars   # variables resolved at init time
```

---

## Feature 3 — `-exclude` Flag

**Makefile target:** `make demo-exclude`

Terraform's `-target` plans **only** the specified resource. When you want to plan everything except one resource, you have to `-target` every other resource manually — impossible at scale.

OpenTofu ships the inverse: `-exclude`.

```sh
# OpenTofu — skip one resource (and anything that depends on it)
tofu plan -exclude=aws_ssm_parameter.app_secret

# Terraform equivalent — target every other resource by hand
terraform plan \
  -target=aws_kms_key.demo \
  -target=aws_s3_bucket.app \
  -target=aws_ssm_parameter.app_config
  # ...and remember to update this list every time a new resource is added
```

In this demo, `app_secret` depends on `app_config`. OpenTofu's `-exclude` understands the dependency graph and skips both automatically — no manual dependency tracking.

---

## Quick Start

**Prerequisites:** [Docker](https://www.docker.com/), [OpenTofu ≥ 1.8](https://opentofu.org/docs/intro/install/), [AWS CLI](https://aws.amazon.com/cli/) (for bootstrapping the state bucket)

```sh
# Clone and enter the project
git clone https://github.com/your-handle/opentofu-floci-demo
cd opentofu-floci-demo

# Start Floci (local AWS on port 4566)
make start

# Init, plan, apply — all three features active
make apply

# Demo 1: see the encrypted state file
make demo-encrypt

# Demo 3: see -exclude in action
make demo-exclude

# Tear everything down
make clean
```

---

## What Gets Provisioned

| Resource | Purpose |
|---|---|
| `aws_kms_key.demo` | KMS key for SSM SecureString |
| `aws_s3_bucket.app` | Application bucket (separate from state bucket) |
| `aws_ssm_parameter.app_config` | Plain SSM parameter |
| `aws_ssm_parameter.app_secret` | SecureString — depends on `app_config`, used in `-exclude` demo |

State is stored in an S3 bucket on Floci (`opentofu-demo-state`) and is AES-256-GCM encrypted by Feature 1.

---

## File Map

```
infra/
├── backend.tf      ← Feature 2: var.* in backend block
├── encryption.tf   ← Feature 1: state + plan encryption
├── providers.tf    ← AWS provider pointing to Floci
├── main.tf         ← KMS, S3, SSM resources (Feature 3 dependency lives here)
├── variables.tf
├── outputs.tf
└── terraform.tfvars
```

---

## Verified Output

All three features were verified running against Floci locally.

### `tofu init` — static evaluation in action
Variables from `terraform.tfvars` resolve `var.region` and `var.state_bucket` inside the `backend {}` block at init time — something that errors in open-source Terraform.

```
Initializing the backend...
Successfully configured the backend "s3"! OpenTofu will automatically
use this backend unless the backend configuration changes.

Initializing provider plugins...
- Installing hashicorp/aws v5.100.0...

OpenTofu has been successfully initialized!
```

### `tofu apply` — 4 resources created
```
aws_ssm_parameter.app_config: Creation complete after 1s [id=/dev/app/config]
aws_kms_key.demo: Creation complete after 5s [id=99ae6ff5-7ed4-42cd-b3a8-0a9cf9911694]
aws_ssm_parameter.app_secret: Creation complete after 0s [id=/dev/app/secret]

Apply complete! Resources: 4 added, 0 changed, 0 destroyed.
```

### Feature 1 — State file is encrypted ciphertext, not JSON
Downloading the raw `.tfstate` from S3 shows this instead of `{"version": 4, "resources": [...]}`:

```
00000000: 7b22 7365 7269 616c 223a 312c 226c 696e  {"serial":1,"lin
00000050: 6572 2e70 626b 6466 322e 6c6f 6361 6c5f  er.pbkdf2.local_
00000100: 6461 7461 223a 226c 7461 4e6e 6835 5241  data":"ltaNnh5RA
00000110: 452f 4d31 7155 3951 7265 416a 3275 5665  E/M1qU9QreAj2uVe
```

The state payload is AES-256-GCM encrypted. The only readable metadata is the key provider reference needed to decrypt it.

### Feature 3 — `-exclude` skips a resource and its dependents
```sh
tofu plan -exclude=aws_ssm_parameter.app_secret
```

```
aws_kms_key.demo: Refreshing state...
aws_s3_bucket.app: Refreshing state...
aws_ssm_parameter.app_config: Refreshing state...
# aws_ssm_parameter.app_secret — not even refreshed, fully excluded
```

Terraform has no equivalent. You would need to `-target` every other resource by name.

---

## License

MIT
