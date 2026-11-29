import test from 'node:test';
import assert from 'node:assert/strict';
import { validatePlan } from './check-plan.mjs';
const safe = () => ({ planned_values: { root_module: { child_modules: [{ resources: [{
  mode: 'managed', type: 'oci_database_autonomous_database', values: {
    is_free_tier: true, db_version: '19c', db_workload: 'OLTP', is_dev_tier: false,
    is_dedicated: false, compute_model: 'OCPU', cpu_core_count: 1,
    data_storage_size_in_gb: 20, is_auto_scaling_enabled: false,
    is_auto_scaling_for_storage_enabled: false, is_mtls_connection_required: true,
    license_model: 'LICENSE_INCLUDED', whitelisted_ips: ['203.0.113.10/32']
  }
}] }] } }, resource_changes: [] });
const db = p => p.planned_values.root_module.child_modules[0].resources[0].values;
test('accepts an Always Free 19c plan', () => assert.deepEqual(validatePlan(safe()), []));
for (const [name, mutate] of Object.entries({
  'paid tier': p => { db(p).is_free_tier = false; },
  'unknown free tier': p => { delete db(p).is_free_tier; },
  'newer version': p => { db(p).db_version = '26ai'; },
  'disabled mTLS': p => { db(p).is_mtls_connection_required = false; },
  'wide ACL': p => { db(p).whitelisted_ips = ['0.0.0.0/0']; },
  'empty ACL': p => { db(p).whitelisted_ips = []; },
  'invalid IPv4': p => { db(p).whitelisted_ips = ['999.0.0.1/32']; },
  'autoscaling': p => { db(p).is_auto_scaling_enabled = true; },
  'replacement': p => { p.resource_changes = [{ mode: 'managed', change: { actions: ['delete', 'create'] } }]; },
  'extra resource': p => { p.planned_values.root_module.resources = [{ mode: 'managed', type: 'oci_core_instance' }]; },
  'incomplete plan': p => { p.complete = false; }
})) test(`rejects ${name}`, () => { const p = safe(); mutate(p); assert.ok(validatePlan(p).length); });
