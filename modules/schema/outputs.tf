output "schema_full_names" {
  description = "Map of schema key to fully qualified name (catalog.schema)."
  value       = { for k, s in databricks_schema.this : k => "${s.catalog_name}.${s.name}" }
}

output "schemas" {
  description = "Full schema resource attributes."
  value       = databricks_schema.this
}
