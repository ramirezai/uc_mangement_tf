output "policy_ids" {
  description = "Map of cluster policy name to policy id."
  value       = { for k, p in databricks_cluster_policy.this : k => p.id }
}
