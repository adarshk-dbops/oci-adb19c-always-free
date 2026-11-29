provider "oci" {
  region = var.region
}

data "oci_identity_region_subscriptions" "tenancy" {
  tenancy_id = var.tenancy_ocid
}

module "autonomous_database" {
  source = "../../modules/autonomous-database"

  compartment_ocid = var.compartment_ocid
  region           = var.region
  home_region      = one([for r in data.oci_identity_region_subscriptions.tenancy.region_subscriptions : r.region_name if r.is_home_region])
  db_name          = var.db_name
  display_name     = var.display_name
  admin_password   = var.admin_password
  allowed_cidrs    = var.allowed_cidrs
  freeform_tags = {
    ManagedBy   = "Terraform"
    Repository  = "adarshk-dbops/oci-adb19c-always-free"
    Environment = "free"
  }
}
