resource "databricks_tag_policy" "this" {
  for_each = var.tag_policies

  tag_key     = each.key
  description = each.value.description

  values = [for v in each.value.allowed_values : { name = v }]
}
