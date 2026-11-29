output "database_id" {
  description = "Autonomous Database OCID."
  value       = module.autonomous_database.database_id
  sensitive   = true
}

output "database_name" {
  description = "Database name. No credentials or wallet are output."
  value       = module.autonomous_database.database_name
}
