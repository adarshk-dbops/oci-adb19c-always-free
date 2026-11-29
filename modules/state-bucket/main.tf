terraform {
  required_version = ">= 1.17.2, < 2.0.0"
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = ">= 9.15.0, < 10.0.0"
    }
  }
}

resource "oci_objectstorage_bucket" "this" {
  compartment_id = var.compartment_ocid
  namespace      = var.namespace
  name           = var.name
  access_type    = "NoPublicAccess"
  storage_tier   = "Standard"
  versioning     = "Enabled"
  freeform_tags  = { ManagedBy = "Terraform", Purpose = "Terraform state" }

  lifecycle {
    prevent_destroy = true
  }
}
