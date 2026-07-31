locals {
  by_type = {
    catalog            = { for k, v in var.grants : k => v if v.securable_type == "catalog" }
    schema             = { for k, v in var.grants : k => v if v.securable_type == "schema" }
    table              = { for k, v in var.grants : k => v if v.securable_type == "table" }
    volume             = { for k, v in var.grants : k => v if v.securable_type == "volume" }
    external_location  = { for k, v in var.grants : k => v if v.securable_type == "external_location" }
    storage_credential = { for k, v in var.grants : k => v if v.securable_type == "storage_credential" }
  }
}

resource "databricks_grants" "catalog" {
  for_each = local.by_type.catalog
  catalog  = each.value.securable_name

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.value.principal
      privileges = grant.value.privileges
    }
  }
}

resource "databricks_grants" "schema" {
  for_each = local.by_type.schema
  schema   = each.value.securable_name

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.value.principal
      privileges = grant.value.privileges
    }
  }
}

resource "databricks_grants" "table" {
  for_each = local.by_type.table
  table    = each.value.securable_name

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.value.principal
      privileges = grant.value.privileges
    }
  }
}

resource "databricks_grants" "volume" {
  for_each = local.by_type.volume
  volume   = each.value.securable_name

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.value.principal
      privileges = grant.value.privileges
    }
  }
}

resource "databricks_grants" "external_location" {
  for_each          = local.by_type.external_location
  external_location = each.value.securable_name

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.value.principal
      privileges = grant.value.privileges
    }
  }
}

resource "databricks_grants" "storage_credential" {
  for_each           = local.by_type.storage_credential
  storage_credential = each.value.securable_name

  dynamic "grant" {
    for_each = each.value.grants
    content {
      principal  = grant.value.principal
      privileges = grant.value.privileges
    }
  }
}
