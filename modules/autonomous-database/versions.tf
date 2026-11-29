terraform {
  required_version = ">= 1.17.2, < 2.0.0"
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = ">= 9.15.0, < 10.0.0"
    }
  }
}
