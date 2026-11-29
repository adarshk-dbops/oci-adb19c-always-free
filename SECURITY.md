# Security

Report security issues privately to the repository owner through GitHub private vulnerability reporting when enabled. Never put credentials, private OCI details or state in public issues.

Never commit signing keys, wallets, populated variable/backend files, state, JSON plans or binary plans. Terraform `sensitive` redacts supported display paths; it does **not** encrypt state/plans. The ADMIN password remains in these files. Restrict bucket access and historical versions as carefully as live credentials.

Only trusted `main` deployments access environment secrets. Fork PRs validate without credentials. Review workflow, script, module and dependency changes carefully: malicious approved code can exfiltrate secrets despite GitHub encryption. Keep branch/environment protections enabled and repository writes restricted.

Use a dedicated OCI identity and rotate API/ADMIN credentials through controlled changes. Revoke leaked keys immediately, remove exposed logs/artifacts and follow incident procedures. Never enable Terraform trace logs, shell tracing or credential dumps on a public run.

The pipeline does not download wallets. Retrieve wallets on a trusted client, use a separate wallet password and create least-privilege database users for applications instead of using ADMIN.
