variable "policies" {
  description = <<-EOT
    Map of cluster policies, keyed by policy name. Each `definition` is the
    policy body as a map of constraint objects (it will be JSON-encoded).
    See https://docs.databricks.com/aws/en/admin/clusters/policy-definition
  EOT
  type = map(object({
    # `any` (not map(any)): each constraint has a different shape — allowlist has
    # `values`, regex has `pattern`, range has `maxValue`, etc. map(any) would
    # force them all to the same type and fail. It is jsonencode()d in main.tf.
    definition            = any
    description           = optional(string, "Managed by Terraform")
    max_clusters_per_user = optional(number)
  }))
  default = {}
}
