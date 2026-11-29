import { pathToFileURL } from 'node:url';

export function validatePlan(plan) {
  const errors = [];
  if (plan.errored || plan.complete === false) errors.push('Plan is incomplete or errored');
  function resources(module) {
    return [...(module?.resources ?? []), ...(module?.child_modules ?? []).flatMap(resources)];
  }
  const managed = resources(plan.planned_values?.root_module).filter(r => r.mode === 'managed');
  if (managed.length !== 1 || managed[0]?.type !== 'oci_database_autonomous_database') {
    errors.push('Exactly one managed Autonomous Database is allowed; additional resources require policy review');
  }
  for (const change of plan.resource_changes ?? []) {
    if (change.mode === 'managed' && change.change?.actions?.includes('delete')) errors.push('Delete/replacement is prohibited');
  }
  const db = managed.find(r => r.type === 'oci_database_autonomous_database')?.values ?? {};
  const expected = { is_free_tier: true, db_version: '19c', db_workload: 'OLTP',
    is_dev_tier: false, is_dedicated: false, compute_model: 'OCPU', cpu_core_count: 1,
    data_storage_size_in_gb: 20, is_auto_scaling_enabled: false,
    is_auto_scaling_for_storage_enabled: false, is_mtls_connection_required: true,
    license_model: 'LICENSE_INCLUDED' };
  for (const [key, value] of Object.entries(expected)) {
    if (db[key] !== value) errors.push(`Required setting is missing, unknown or unsafe: ${key}`);
  }
  if (db.subnet_id || db.private_endpoint_label || db.is_local_data_guard_enabled || db.is_data_guard_enabled) {
    errors.push('Private endpoints or Data Guard are outside Always Free scope');
  }
  const cidrs = db.whitelisted_ips;
  const narrowIPv4 = c => {
    if (typeof c !== 'string' || !/^\d{1,3}(\.\d{1,3}){3}\/(2[4-9]|3[0-2])$/.test(c)) return false;
    return c.split('/')[0].split('.').every(x => Number(x) <= 255);
  };
  if (!Array.isArray(cidrs) || !cidrs.length || !cidrs.every(narrowIPv4)) errors.push('A /24-or-narrower IPv4 allowlist is mandatory');
  return errors;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  let input = '';
  for await (const chunk of process.stdin) input += chunk;
  try {
    const errors = validatePlan(JSON.parse(input));
    if (errors.length) {
      for (const error of errors) console.error(`Policy: ${error}`);
      process.exitCode = 1;
    } else console.log('Plan passed: one Always Free 19c database; mTLS and narrow ACL; no deletions or replacements.');
  } catch {
    console.error('Policy: invalid Terraform plan JSON');
    process.exitCode = 1;
  }
}
