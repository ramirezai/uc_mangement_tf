resource "databricks_budget_policy" "this" {
  provider = databricks.account
  for_each = var.budget_policies

  policy_name           = each.key
  binding_workspace_ids = each.value.binding_workspace_ids

  custom_tags = [
    for k, v in each.value.custom_tags : {
      key   = k
      value = v
    }
  ]
}
