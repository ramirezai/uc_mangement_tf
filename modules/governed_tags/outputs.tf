output "tag_keys" {
  description = "List of governed tag keys created."
  value       = keys(databricks_tag_policy.this)
}

output "tag_policies" {
  description = "Full tag policy resource attributes, keyed by tag key."
  value       = databricks_tag_policy.this
}
