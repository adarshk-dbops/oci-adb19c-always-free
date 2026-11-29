# OCI Always Free Autonomous Database 19c

Terraform and GitHub Actions for **one Always Free Oracle 19c Autonomous Transaction Processing database**. Owner: [adarshk-dbops](https://github.com/adarshk-dbops).

The module fixes `is_free_tier = true`, Oracle `19c`, one OCPU and 20 GB storage. There is no paid-tier fallback. Provisioning fails if capacity, quota or 19c eligibility is unavailable. Autoscaling is disabled; mTLS and an explicit IPv4 allowlist are required. Always Free uses a public endpoint; private endpoints are unsupported.

**Prerequisites:** an OCI tenancy with an available Always Free database slot, its home region, an application compartment, a private state bucket and a dedicated OCI API signing credential. Publishing these files alone does not provision a database.

## Layout

```text
.github/workflows/ci.yml        Unprivileged PR validation and mocked tests
.github/workflows/deploy.yml    Main-only plan, policy check and exact-plan apply
bootstrap/                     One-time Terraform state-bucket provisioning
environments/free/             Deployable root, examples and Terraform tests
modules/autonomous-database/   Reusable Always Free 19c module
modules/state-bucket/          Private, versioned Object Storage bucket
scripts/                       Credential preparation and tested plan policies
docs/iam.md                    Scoped IAM setup
docs/operations.md             Operations, troubleshooting and recovery
```

## Pipeline

1. Pull requests run formatting, backend-free initialization, validation, mocked Terraform tests and plan-policy unit tests. These jobs receive **no OCI secrets** and do not contact your tenancy.
2. Pushes to `main` run the same CI, then enter the `production` environment. Configure protection before adding credentials.
3. Deployment initializes native OCI remote state with locking, saves a binary plan and checks its JSON through `scripts/check-plan.mjs`.
4. The policy rejects paid tier, unknown required settings, different versions, extra resources, deletion/replacement, disabled mTLS, broad ACLs and autoscaling. Apply consumes **that exact binary plan**.
5. Manual **Deploy Always Free 19c** runs offer `plan` (default) or `apply`. Only `main` can deploy. A later apply always creates and checks a fresh plan.

The concurrency group and backend lock serialize writers. Plans, state and keys are never uploaded as artifacts. The runner deletes temporary credential/plan files on completion. `prevent_destroy` blocks ordinary Terraform deletion of the database and state bucket; it cannot prevent OCI service reclamation or deliberate administrator changes.

## 1. OCI access and tools

Use a dedicated automation user/group scoped to the application compartment and state bucket, following [docs/iam.md](docs/iam.md). Do not use tenancy administrator credentials. Register its API signing public key in OCI; store the corresponding unencrypted PEM private key securely.

This implementation uses API-key authentication supported by both the OCI provider and native state backend. It does not assume a GitHub OIDC federation already exists in your tenancy. Moving to workload identity requires verified OCI trust and backend-compatible authentication.

Install Terraform **1.17.2**, Git and Node.js 22+ locally. OCI provider **9.15.0** is pinned with committed root checksum lockfiles. Commands below use Bash. In PowerShell, use `$env:NAME = 'value'` for environment variables. Supply credentials through your secure secret mechanism, never shell history.

## 2. Bootstrap remote state once

Use a trusted workstation with an OCI `~/.oci/config` profile (`tenancy`, `user`, `fingerprint`, `key_file`, `region`) and an operator identity allowed to create the bucket. CI does not need bucket creation privileges.

```bash
cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars
# Edit the ignored file: home region, state compartment, namespace, unique bucket name.
terraform -chdir=bootstrap init -lockfile=readonly
terraform -chdir=bootstrap plan -out=bootstrap.tfplan
terraform -chdir=bootstrap apply bootstrap.tfplan
```

Bootstrap initially uses local state. Retain it on encrypted, access-controlled storage with a secure backup. After bucket creation, migrate bootstrap state to the new bucket with a **different key** from database state:

```bash
# This generated file is intentionally ignored.
printf 'terraform {\n  backend "oci" {}\n}\n' > bootstrap/backend.tf
cp environments/free/backend.tfbackend.example bootstrap/backend.tfbackend
# Edit bucket, namespace, region; set key to bootstrap/terraform.tfstate.
terraform -chdir=bootstrap init -migrate-state -backend-config=backend.tfbackend
```

Verify migrated state is readable before disposing of local copies under your retention policy. Never reuse the database state key. Do not add bucket retention rules that prevent deletion of Terraform lock objects. Versioning enables state recovery; monitor retained versions and requests against shared free allowances. Oracle-managed storage encryption is used without adding a Vault/KMS resource.

## 3. GitHub configuration

In **Settings → Environments**, create `production` before adding credentials:

- Restrict deployment branches to selected branch `main`, with no tags.
- Add required review when available. For a solo maintainer, allow self-approval; for independent review, add a second maintainer and prevent self-review.
- Limit repository write and environment administration access to trusted maintainers.

Add these **environment secrets**, individually:

| Secret | Value |
| --- | --- |
| `OCI_TENANCY_OCID` | Tenancy OCID |
| `OCI_USER_OCID` | Dedicated automation user OCID |
| `OCI_COMPARTMENT_OCID` | Database compartment OCID |
| `OCI_FINGERPRINT` | API signing key fingerprint |
| `OCI_API_PRIVATE_KEY` | Complete unencrypted PEM private key with actual newlines |
| `ADB_ADMIN_PASSWORD` | 12–30 characters, uppercase/lowercase/digit; no whitespace, double quote, colon or ADMIN |
| `ADB_ALLOWED_CIDRS` | JSON list of public client egress CIDRs, e.g. `["203.0.113.10/32"]`; replace this documentation address |

Add these **environment variables**:

| Variable | Value |
| --- | --- |
| `OCI_REGION` | Actual tenancy home region, e.g. `ap-mumbai-1` |
| `TF_STATE_BUCKET` | Bootstrapped private bucket name |
| `TF_STATE_NAMESPACE` | OCI Object Storage namespace |
| `ADB_DB_NAME` | Optional; default `ADB19CFREE`; 1–14 letters/digits, starting with a letter |
| `ADB_DISPLAY_NAME` | Optional; default `adb19c-always-free` |

CIDRs are secret to keep client network details out of public configuration. Prefer individual `/32` addresses; the module rejects prefixes broader than `/24`. GitHub hosted runners use the OCI management API and do not need SQL endpoint access. Do not place private information in resource names/tags: logs can expose metadata.

Configure a `main` branch ruleset requiring pull requests and the **Validate Terraform and policies** status check; block force pushes/deletion. Require code-owner review when another maintainer is available. Set the default Actions token to read-only and enable secret scanning/push protection when available. The workflows already use full SHA action pins, no persisted checkout credentials, job timeouts and Dependabot updates. Committing YAML does not configure GitHub branch/environment protections.

Finally set the **repository-level Actions variable** `DEPLOY_ENABLED` to `true` (not an environment variable). Until then CI runs and deployment is skipped. This keeps initial publication safe while secrets, state and protections are being configured.

## 4. Provision

After bootstrap and configuration, choose **Actions → Deploy Always Free 19c → Run workflow → main → plan**. Review the result: one free 19c database, no destroy or replacement. Run with `apply` and approve the environment gate if configured. Subsequent merges to `main` validate and apply through the same gate.

Provisioning takes several minutes. Confirm the workflow succeeds and OCI shows **Available**, version **19c**, and **Always Free**. A failed apply is not proof of rollback: inspect OCI and remote state before retrying. Do not create another database manually to bypass capacity errors.

## Validation and local use

```bash
terraform fmt -check -recursive
terraform -chdir=environments/free init -backend=false -lockfile=readonly
terraform -chdir=environments/free validate
terraform -chdir=environments/free test
terraform -chdir=bootstrap init -backend=false -lockfile=readonly
terraform -chdir=bootstrap validate
node --test scripts/check-plan.test.mjs
```

Tests mock OCI and create no resources. For a local real plan, copy the environment examples to ignored `terraform.tfvars` and `backend.tfbackend`, configure OCI authentication and supply `TF_VAR_admin_password` securely:

```bash
terraform -chdir=environments/free init -reconfigure -backend-config=backend.tfbackend
terraform -chdir=environments/free plan -lock-timeout=5m -out=local.tfplan
terraform -chdir=environments/free show -json local.tfplan | node scripts/check-plan.mjs
# Review the actual plan and passing policy before applying:
terraform -chdir=environments/free apply local.tfplan
```

Never run local writes concurrently with CI. Provider upgrades require coordinated version constraints, lockfiles and policy review. Update both root lockfiles using `terraform providers lock -platform=linux_amd64 -platform=windows_amd64` in their directories; use `init -upgrade` when changing the provider version. CLI upgrades also require updating `.terraform-version`, constraints and workflows.

## Free tier limits and costs

Oracle currently lists 19c for Always Free, with two databases per tenancy and 20 GB per database in the home region. Capacity is not guaranteed. Inactive databases can be stopped and reclaimed; Always Free is not an always-running SLA. Retain secure data exports. See [docs/operations.md](docs/operations.md).

The database is configured as Always Free. State storage consumes the tenancy's shared Object Storage allowance: existing usage, retained versions, requests and service/pricing changes can incur charges on paid tenancies. This repository adds no compute runners, VCN, NAT gateway, Data Guard, private endpoint or paid backup service. Terraform policy is a delivery guardrail, not an OCI billing cap.

## Official references

- [Oracle Always Free versions, limits, home region and inactivity](https://docs.oracle.com/en-us/iaas/autonomous-database-serverless/doc/autonomous-always-free.html)
- [OCI Autonomous Database Terraform resource](https://registry.terraform.io/providers/oracle/oci/9.15.0/docs/resources/database_autonomous_database)
- [Native OCI backend, locking and permissions](https://developer.hashicorp.com/terraform/language/backend/oci)
- [GitHub Actions security guidance](https://docs.github.com/en/actions/reference/security/secure-use)
