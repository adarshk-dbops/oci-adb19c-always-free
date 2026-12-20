terraform {
  required_version = "= 1.17.2"
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "10.0.0"
    }
  }
  backend "oci" {}
}
