output "policy_ids" {
  description = "Map of budget policy name to policy id."
  value       = { for k, p in databricks_budget_policy.this : k => p.policy_id }
}
