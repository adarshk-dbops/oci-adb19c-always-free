# Operations runbook

## Verify

Confirm the apply job succeeds and OCI shows the intended database `AVAILABLE`, version 19c, Always Free, mTLS required and the expected ACL in the correct home region/compartment. On a trusted terminal, obtain its OCID with `terraform -chdir=environments/free output -raw database_id`. Download the wallet to a trusted client and execute `select banner from v$version;` with an authorized SQL client. The pipeline verifies provisioning; it does not perform SQL connectivity testing or download wallets.

## Troubleshoot

- Missing configuration: populate every required `production` secret/variable. Never hardcode credentials in YAML.
- Home-region failure: use the actual tenancy home region. A selected console region is not proof of home region.
- 19c eligibility failure: inspect available Autonomous Database versions and current Oracle service availability. Do not change tier/version as a workaround.
- Capacity/quota: inspect existing free instances across the tenancy; wait/retry after resolving the limit. There is no paid fallback.
- Authorization: check user/key/fingerprint pairing, compartment permissions and bucket object rights. Do not print private keys.
- SQL connectivity: check the client's current public egress IP, ACL, wallet and service name. GitHub runners do not need to be in the SQL allowlist.

## State, locks and interrupted applies

Prove no CI/local Terraform process owns a lock before using `terraform force-unlock <LOCK_ID>`. Never bypass active writers with `-lock=false` or manual lock-object deletion. The shared workflow concurrency group applies to this database state.

For recovery, stop writers, securely back up current state and recover a known-good bucket object version under a maintenance change. State contains passwords. Compare a fresh plan with OCI before applying.

An apply timeout may leave a successfully created database. Inspect OCI/state before retrying. If the intended database exists but is absent from state, import through this root and the same backend with all variables/credentials configured:

```bash
terraform -chdir=environments/free import 'module.autonomous_database.oci_database_autonomous_database.this' <database-ocid>
terraform -chdir=environments/free plan
```

Stop on replacement or tier-change proposals. Use manual `plan` mode for drift checks; no recurring workflow is scheduled.

## Rotate credentials

Update the ADMIN environment secret and run a reviewed apply; then update clients. Old passwords may remain in older state versions, so protect versions and use your retention policy. For API rotation, register the new public key, update fingerprint/private-key secrets together, verify a plan and revoke the old key. Keep wallet/application credentials separate.

## Inactivity and retention

Oracle currently documents automatic stop after seven inactive days and possible permanent reclamation after 90 cumulative stopped/inactive days. Check current OCI notices/rules. Export important data securely and test import; Always Free lacks paid-tier restore, manual Object Storage backups and Data Guard. No artificial keep-alive workload is created.

## Intentional teardown

There is no destroy workflow. `prevent_destroy` and the plan policy block normal database deletion. For an explicitly approved teardown, export required data, stop CI writers, review a dedicated change removing protection and use a trusted operator workstation with the same backend to review/destroy. Keep the state bucket until dependencies and retention requirements are resolved. Never delete state as a teardown shortcut.
