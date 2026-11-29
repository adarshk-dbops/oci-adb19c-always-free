# OCI IAM setup

Have a tenancy administrator create a dedicated automation user/group, a database compartment and preferably a separate state compartment. Register an API signing public key for that user. Keep the corresponding private key only in approved secure storage and the GitHub `production` environment secret.

These compartment-scoped policy statements are a starting point. Replace identity-domain/group names, compartments and bucket name, and validate operations against your tenancy's current IAM documentation:

```text
Allow group <domain>/<automation-group> to manage autonomous-databases in compartment <database-compartment>
Allow group <domain>/<automation-group> to inspect tenancies in tenancy
Allow group <domain>/<automation-group> to manage objects in compartment <state-compartment> where target.bucket.name = '<state-bucket>'
```

Tenancy inspection supports the home-region subscription check. Database scope supports deployment and version discovery; confirm exact permissions for your tenancy. Bucket-scoped object access supports state read/write plus lock creation/deletion. Native OCI locking needs object inspect/create/delete/read. CI does not need bucket management or IAM management; use a separate operator identity to bootstrap the bucket.

Do not grant `manage all-resources in tenancy`. Dedicate the state bucket to this repository because the object rule grants access to sensitive state. If an operation is denied, add only the specific documented missing permission.

`manage autonomous-databases` includes potentially destructive and paid-database operations inside the compartment. Terraform protection and plan policy block ordinary pipeline deletions/non-free plans; they do not revoke OCI privileges. Review fine-grained IAM and service limits with the tenancy administrator for stronger governance. Code alone is not a billing boundary.

References: [Database IAM](https://docs.oracle.com/en-us/iaas/Content/Identity/Reference/databasepolicyreference.htm), [OCI backend permissions](https://developer.hashicorp.com/terraform/language/backend/oci), [Object Storage IAM](https://docs.oracle.com/en-us/iaas/Content/Identity/Reference/objectstoragepolicyreference.htm).
