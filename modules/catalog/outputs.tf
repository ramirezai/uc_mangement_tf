output "catalog_names" {
  description = "Map of catalog key to created catalog name."
  value       = { for k, c in databricks_catalog.this : k => c.name }
}

output "catalogs" {
  description = "Full catalog resource attributes, keyed by catalog name."
  value       = databricks_catalog.this
}
