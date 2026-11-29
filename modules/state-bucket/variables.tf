variable "compartment_ocid" {
  description = "State compartment OCID; separate from application resources if possible."
  type        = string
}
variable "namespace" {
  description = "Object Storage namespace."
  type        = string
}
variable "name" {
  description = "Unique private bucket name."
  type        = string
}
