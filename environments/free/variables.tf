variable "tenancy_ocid" {
  description = "OCI tenancy OCID, used to verify the home region."
  type        = string
  validation {
    condition     = can(regex("^ocid1\\.tenancy\\.", var.tenancy_ocid))
    error_message = "Provide a tenancy OCID."
  }
}

variable "compartment_ocid" {
  description = "Dedicated compartment for the Always Free database."
  type        = string
  validation {
    condition     = can(regex("^ocid1\\.compartment\\.", var.compartment_ocid))
    error_message = "Provide a compartment OCID, not the tenancy root."
  }
}

variable "region" {
  description = "Tenancy home region; verified against OCI subscriptions."
  type        = string
}

variable "db_name" {
  description = "Unique database name within the tenancy and region."
  type        = string
  default     = "ADB19CFREE"
}

variable "display_name" {
  description = "Console display name."
  type        = string
  default     = "adb19c-always-free"
}

variable "admin_password" {
  description = "ADMIN password. Supply only through a secret environment variable."
  type        = string
  sensitive   = true
}

variable "allowed_cidrs" {
  description = "Explicit IPv4 CIDRs allowed to connect to the public database endpoint."
  type        = set(string)
  sensitive   = true
}
