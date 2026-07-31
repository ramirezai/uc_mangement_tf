resource "databricks_schema" "this" {
  for_each = var.schemas

  catalog_name  = each.value.catalog_name
  name          = each.value.schema_name
  comment       = each.value.comment
  owner         = each.value.owner
  properties    = each.value.properties
  force_destroy = each.value.force_destroy
}
