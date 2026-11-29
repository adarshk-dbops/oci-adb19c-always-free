output "bucket_name" {
  description = "Private versioned state bucket."
  value       = oci_objectstorage_bucket.this.name
}
