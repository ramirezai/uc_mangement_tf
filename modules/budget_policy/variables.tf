variable "budget_policies" {
  description = <<-EOT
    Budget policies for serverless compute cost attribution, keyed by policy name.
    custom_tags are applied to usage records for chargeback/reporting.
    binding_workspace_ids empty = applies account-wide.
  EOT
  type = map(object({
    custom_tags           = optional(map(string), {})
    binding_workspace_ids = optional(list(number), [])
  }))
  default = {}
}
