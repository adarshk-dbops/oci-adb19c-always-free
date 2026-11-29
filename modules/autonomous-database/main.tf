data "oci_database_autonomous_db_versions" "available" {
  compartment_id = var.compartment_ocid
  db_workload    = "OLTP"
}

resource "oci_database_autonomous_database" "this" {
  compartment_id                      = var.compartment_ocid
  db_name                             = var.db_name
  display_name                        = var.display_name
  admin_password                      = var.admin_password
  db_version                          = "19c"
  db_workload                         = "OLTP"
  is_free_tier                        = true
  is_dev_tier                         = false
  is_dedicated                        = false
  compute_model                       = "OCPU"
  cpu_core_count                      = 1
  data_storage_size_in_gb             = 20
  is_auto_scaling_enabled             = false
  is_auto_scaling_for_storage_enabled = false
  is_mtls_connection_required         = true
  whitelisted_ips                     = sort(tolist(var.allowed_cidrs))
  license_model                       = "LICENSE_INCLUDED"
  freeform_tags                       = var.freeform_tags

  lifecycle {
    prevent_destroy = true
    precondition {
      condition     = var.region == var.home_region
      error_message = "Always Free must be provisioned in the tenancy home region."
    }
    precondition {
      condition = anytrue([
        for version in data.oci_database_autonomous_db_versions.available.autonomous_db_versions :
        version.version == "19c" && version.is_free_tier_enabled
      ])
      error_message = "OCI does not advertise Always Free 19c for this region/workload. No paid or newer-version fallback is allowed."
    }
  }

  timeouts {
    create = "60m"
    update = "60m"
    delete = "60m"
  }
}
