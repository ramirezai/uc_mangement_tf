resource "databricks_catalog" "this" {
  for_each = var.catalogs

  name           = each.key
  comment        = each.value.comment
  owner          = each.value.owner
  isolation_mode = each.value.isolation_mode
  storage_root   = each.value.storage_root
  properties     = each.value.properties
  force_destroy  = each.value.force_destroy
}
