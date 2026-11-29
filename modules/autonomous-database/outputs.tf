output "database_id" {
  description = "Autonomous Database OCID."
  value       = oci_database_autonomous_database.this.id
}
output "database_name" {
  description = "Autonomous Database name."
  value       = oci_database_autonomous_database.this.db_name
}
