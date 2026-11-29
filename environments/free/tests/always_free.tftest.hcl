mock_provider "oci" {
  mock_data "oci_identity_region_subscriptions" {
    defaults = {
      region_subscriptions = [{ region_name = "ap-mumbai-1", is_home_region = true }]
    }
  }
  mock_data "oci_database_autonomous_db_versions" {
    defaults = {
      autonomous_db_versions = [{ version = "19c", is_free_tier_enabled = true }]
    }
  }
}

variables {
  tenancy_ocid     = "ocid1.tenancy.oc1..example"
  compartment_ocid = "ocid1.compartment.oc1..example"
  region           = "ap-mumbai-1"
  admin_password   = "ExampleOnly9Password"
  allowed_cidrs    = ["203.0.113.10/32"]
}

run "free_database_contract" {
  command = plan
  assert {
    condition     = output.database_name == "ADB19CFREE"
    error_message = "Database name differs from the expected default."
  }
}

run "module_security_and_cost_contract" {
  command = plan
  module {
    source = "../../modules/autonomous-database"
  }
  variables {
    home_region  = "ap-mumbai-1"
    db_name      = "ADB19CFREE"
    display_name = "test-free-db"
  }
  assert {
    condition = (
      oci_database_autonomous_database.this.is_free_tier &&
      oci_database_autonomous_database.this.db_version == "19c" &&
      oci_database_autonomous_database.this.cpu_core_count == 1 &&
      oci_database_autonomous_database.this.data_storage_size_in_gb == 20 &&
      !oci_database_autonomous_database.this.is_auto_scaling_enabled &&
      !oci_database_autonomous_database.this.is_auto_scaling_for_storage_enabled &&
      oci_database_autonomous_database.this.is_mtls_connection_required
    )
    error_message = "Free-tier sizing, 19c, mTLS or autoscaling policy regressed."
  }
}

run "reject_wrong_region" {
  command = plan
  module {
    source = "../../modules/autonomous-database"
  }
  variables {
    home_region  = "us-ashburn-1"
    db_name      = "ADB19CFREE"
    display_name = "test-free-db"
  }
  expect_failures = [oci_database_autonomous_database.this]
}

run "reject_paid_only_version" {
  command = plan
  module {
    source = "../../modules/autonomous-database"
  }
  variables {
    home_region  = "ap-mumbai-1"
    db_name      = "ADB19CFREE"
    display_name = "test-free-db"
  }
  override_data {
    target = data.oci_database_autonomous_db_versions.available
    values = {
      autonomous_db_versions = [{ version = "19c", is_free_tier_enabled = false }]
    }
  }
  expect_failures = [oci_database_autonomous_database.this]
}

run "reject_open_acl" {
  command = plan
  module {
    source = "../../modules/autonomous-database"
  }
  variables {
    home_region   = "ap-mumbai-1"
    db_name       = "ADB19CFREE"
    display_name  = "test-free-db"
    allowed_cidrs = ["0.0.0.0/0"]
  }
  expect_failures = [var.allowed_cidrs]
}

run "reject_weak_password" {
  command = plan
  module {
    source = "../../modules/autonomous-database"
  }
  variables {
    home_region    = "ap-mumbai-1"
    db_name        = "ADB19CFREE"
    display_name   = "test-free-db"
    admin_password = "weak"
  }
  expect_failures = [var.admin_password]
}
