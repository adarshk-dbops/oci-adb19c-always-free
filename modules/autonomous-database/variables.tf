variable "compartment_ocid" {
  description = "Target compartment OCID."
  type        = string
}
variable "region" {
  description = "Selected provider region."
  type        = string
}
variable "home_region" {
  description = "Home region obtained from OCI, not a deployment override."
  type        = string
}
variable "db_name" {
  description = "1-14 alphanumeric characters, starting with a letter (19c-compatible)."
  type        = string
  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9]{0,13}$", var.db_name))
    error_message = "Use 1-14 letters/digits, starting with a letter."
  }
}
variable "display_name" {
  description = "Console display name."
  type        = string
}
variable "admin_password" {
  description = "12-30 characters: upper/lowercase letters and digits; no double quote, colon, whitespace or ADMIN."
  type        = string
  sensitive   = true
  validation {
    condition = (
      length(var.admin_password) >= 12 && length(var.admin_password) <= 30 &&
      can(regex("[A-Z]", var.admin_password)) &&
      can(regex("[a-z]", var.admin_password)) &&
      can(regex("[0-9]", var.admin_password)) &&
      !can(regex("[\"[:space:]:]", var.admin_password)) &&
      !strcontains(upper(var.admin_password), "ADMIN")
    )
    error_message = "Password does not meet the Autonomous Database ADMIN password requirements."
  }
}
variable "allowed_cidrs" {
  description = "Nonempty IPv4 allowlist; each prefix must be /24 or narrower."
  type        = set(string)
  sensitive   = true
  validation {
    condition = length(var.allowed_cidrs) > 0 && alltrue([
      for cidr in var.allowed_cidrs :
      can(cidrnetmask(cidr)) && try(tonumber(split("/", cidr)[1]) >= 24, false)
    ])
    error_message = "Supply at least one valid IPv4 CIDR with prefix /24 through /32; use /32 for an individual client."
  }
}
variable "freeform_tags" {
  description = "Non-sensitive ownership tags."
  type        = map(string)
  default     = {}
}
