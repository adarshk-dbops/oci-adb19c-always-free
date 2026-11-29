terraform {
  required_version = "= 1.17.2"
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "= 9.15.0"
    }
  }
}

provider "oci" {
  region = var.region
}

module "state_bucket" {
  source           = "../modules/state-bucket"
  compartment_ocid = var.compartment_ocid
  namespace        = var.namespace
  name             = var.bucket_name
}

output "bucket_name" {
  description = "Name to set as TF_STATE_BUCKET in GitHub."
  value       = module.state_bucket.bucket_name
}
