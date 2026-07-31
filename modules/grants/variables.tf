variable "grants" {
  description = <<-EOT
    Map of Unity Catalog grant sets, keyed by an arbitrary label.
    Each entry targets one securable (by type + full name) and lists the
    principal -> privileges to assign. This uses the authoritative
    `databricks_grants` resource, so the listed grants become the complete
    set of grants managed by Terraform for that securable.

    Supported securable_type values:
      catalog, schema, table, volume, external_location, storage_credential
  EOT
  type = map(object({
    securable_type = string
    securable_name = string
    grants = list(object({
      principal  = string
      privileges = list(string)
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for g in var.grants : contains(
        ["catalog", "schema", "table", "volume", "external_location", "storage_credential"],
        g.securable_type
      )
    ])
    error_message = "securable_type must be one of: catalog, schema, table, volume, external_location, storage_credential."
  }
}
