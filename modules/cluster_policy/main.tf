resource "databricks_cluster_policy" "this" {
  for_each = var.policies

  name                  = each.key
  description           = each.value.description
  definition            = jsonencode(each.value.definition)
  max_clusters_per_user = each.value.max_clusters_per_user
}
