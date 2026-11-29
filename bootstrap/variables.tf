variable "region" {
  description = "Region for the state bucket, normally the tenancy home region."
  type        = string
}
variable "compartment_ocid" {
  description = "State bucket compartment OCID."
  type        = string
}
variable "namespace" {
  description = "Object Storage namespace from tenancy details."
  type        = string
}
variable "bucket_name" {
  description = "Unique bucket name."
  type        = string
}
