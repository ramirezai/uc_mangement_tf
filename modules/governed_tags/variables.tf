variable "tag_policies" {
  description = <<-EOT
    Governed tag definitions, keyed by tag key. Governed tags (not plain tags)
    are required for Unity Catalog ABAC policies. `allowed_values` optionally
    restricts the values that may be assigned; leave empty for a free-form tag.
    NOTE: databricks_tag_policy is a workspace-level resource.
  EOT
  type = map(object({
    description    = optional(string, "Managed by Terraform")
    allowed_values = optional(list(string), [])
  }))
  default = {}
}
