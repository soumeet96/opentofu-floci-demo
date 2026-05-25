.PHONY: start stop bootstrap init plan apply demo-exclude demo-encrypt clean

FLOCI_ENDPOINT := http://localhost:4566
AWS_LOCAL      := AWS_ACCESS_KEY_ID=mock AWS_SECRET_ACCESS_KEY=mock \
                  aws --endpoint-url=$(FLOCI_ENDPOINT) --region us-east-1
TFVARS         := -var-file=terraform.tfvars

# ── Infrastructure lifecycle ──────────────────────────────────────────────────

start:
	docker compose up -d
	@echo "Waiting for Floci to be healthy..."
	@until $(AWS_LOCAL) s3 ls >/dev/null 2>&1; do printf '.'; sleep 1; done
	@echo " ready at $(FLOCI_ENDPOINT)"

stop:
	docker compose down

bootstrap: start
	@echo "Creating state S3 bucket (idempotent)..."
	@$(AWS_LOCAL) s3 mb s3://opentofu-demo-state 2>/dev/null || true

init: bootstrap
	cd infra && tofu init $(TFVARS)

plan: init
	cd infra && tofu plan $(TFVARS)

apply: init
	cd infra && tofu apply $(TFVARS) -auto-approve

clean:
	-cd infra && tofu destroy $(TFVARS) -auto-approve
	docker compose down -v

# ── Feature demos ─────────────────────────────────────────────────────────────

## FEATURE 3: -exclude flag
## Shows the inverse-of-target behaviour Terraform users have been asking for since 2022.
demo-exclude: init
	@echo ""
	@echo "=== Baseline: plan ALL resources ==="
	@echo ""
	cd infra && tofu plan $(TFVARS) -compact-warnings
	@echo ""
	@echo "=== With -exclude=aws_ssm_parameter.app_secret ==="
	@echo "    OpenTofu skips app_secret automatically."
	@echo "    Terraform equivalent: -target every other resource by hand."
	@echo ""
	cd infra && tofu plan $(TFVARS) \
	  -exclude=aws_ssm_parameter.app_secret \
	  -compact-warnings

## FEATURE 1: State encryption
## Applies infra, then downloads the raw state from S3 to prove it's unreadable ciphertext.
demo-encrypt: apply
	@echo ""
	@echo "=== Raw state file from S3 (should be encrypted binary) ==="
	@echo ""
	$(AWS_LOCAL) s3 cp s3://opentofu-demo-state/demo/terraform.tfstate /tmp/tofu-state-raw 2>/dev/null
	@xxd /tmp/tofu-state-raw | head -20
	@echo ""
	@echo "Compare: a plaintext Terraform state would start with: {\"version\": 4, ..."
