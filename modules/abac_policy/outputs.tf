output "policy_ids" {
  description = "Map of ABAC policy name to policy id."
  value       = { for k, p in databricks_policy_info.this : k => p.id }
}

output "tag_assignments" {
  description = "Governed tag assignments managed by this module."
  value       = { for k, a in databricks_entity_tag_assignment.this : k => "${a.entity_type}:${a.entity_name}:${a.tag_key}" }
}
