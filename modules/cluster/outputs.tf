output "cluster_ids" {
  description = "Map of cluster name to cluster id."
  value       = { for k, c in databricks_cluster.this : k => c.id }
}
