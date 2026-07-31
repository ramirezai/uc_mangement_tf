output "catalog_names" {
  value = module.catalog.catalog_names
}

output "schema_full_names" {
  value = module.schema.schema_full_names
}

output "cluster_ids" {
  value = module.cluster.cluster_ids
}

output "cluster_policy_ids" {
  value = module.cluster_policy.policy_ids
}

output "governed_tag_keys" {
  value = module.governed_tags.tag_keys
}

output "abac_policy_ids" {
  value = module.abac.policy_ids
}

output "budget_policy_ids" {
  value = module.budget_policy.policy_ids
}
