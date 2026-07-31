variable "schemas" {
  description = <<-EOT
    Map of schemas to create, keyed by "<catalog>.<schema>".
    The catalog referenced must already exist (create it with the catalog module first).
  EOT
  type = map(object({
    catalog_name  = string
    schema_name   = string
    comment       = optional(string, "Managed by Terraform")
    owner         = optional(string)
    properties    = optional(map(string), {})
    force_destroy = optional(bool, false)
  }))
  default = {}
}
