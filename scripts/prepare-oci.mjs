import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';

// Called only by the protected deployment job. Never print input values.
const required = ['TF_VAR_tenancy_ocid', 'TF_VAR_compartment_ocid', 'TF_VAR_admin_password',
  'TF_VAR_region', 'TF_VAR_allowed_cidrs', 'OCI_USER_OCID', 'OCI_FINGERPRINT',
  'OCI_API_PRIVATE_KEY', 'TF_STATE_BUCKET', 'TF_STATE_NAMESPACE', 'RUNNER_TEMP'];
for (const key of required) {
  if (!process.env[key]?.trim()) throw new Error(`Missing required secret/variable: ${key}`);
}
const env = process.env;
for (const key of required.filter(k => !['OCI_API_PRIVATE_KEY', 'TF_VAR_admin_password', 'TF_VAR_allowed_cidrs'].includes(k))) {
  if (/[\r\n\x00"]/.test(env[key])) throw new Error(`Invalid configuration value: ${key}`);
}
if (!/^ocid1\.tenancy\./.test(env.TF_VAR_tenancy_ocid) ||
    !/^ocid1\.user\./.test(env.OCI_USER_OCID) ||
    !/^ocid1\.compartment\./.test(env.TF_VAR_compartment_ocid)) throw new Error('Invalid OCI OCID configuration');
if (!/^[a-fA-F0-9]{2}(:[a-fA-F0-9]{2}){15}$/.test(env.OCI_FINGERPRINT)) throw new Error('Invalid API key fingerprint');
const cidrs = JSON.parse(env.TF_VAR_allowed_cidrs);
if (!Array.isArray(cidrs) || !cidrs.length || cidrs.some(c => typeof c !== 'string')) throw new Error('ADB_ALLOWED_CIDRS must be a nonempty JSON array of CIDRs');
const key = env.OCI_API_PRIVATE_KEY.replace(/\r\n/g, '\n').trim() + '\n';
if (!/-----BEGIN (RSA )?PRIVATE KEY-----/.test(key)) throw new Error('Provide an unencrypted PEM API signing key');
process.umask(0o077);
const dir = path.join(os.homedir(), '.oci');
const keyFile = path.join(env.RUNNER_TEMP, 'oci-api-key.pem');
await fs.mkdir(dir, { recursive: true, mode: 0o700 });
await fs.writeFile(keyFile, key, { mode: 0o600 });
await fs.writeFile(path.join(dir, 'config'), `[DEFAULT]\ntenancy=${env.TF_VAR_tenancy_ocid}\nuser=${env.OCI_USER_OCID}\nfingerprint=${env.OCI_FINGERPRINT}\nkey_file=${keyFile}\nregion=${env.TF_VAR_region}\n`, { mode: 0o600 });
await fs.writeFile(path.join(env.RUNNER_TEMP, 'backend.tfbackend'),
  `bucket = ${JSON.stringify(env.TF_STATE_BUCKET)}\nnamespace = ${JSON.stringify(env.TF_STATE_NAMESPACE)}\nkey = "adb19c/free/terraform.tfstate"\nregion = ${JSON.stringify(env.TF_VAR_region)}\n`, { mode: 0o600 });
console.log('OCI credentials and private backend configuration prepared.');
