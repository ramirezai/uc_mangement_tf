variable "tag_assignments" {
  description = <<-EOT
    Governed-tag assignments to UC entities, keyed by an arbitrary label.
    entity_type is one of: catalogs, schemas, tables, columns, volumes.
    entity_name is the fully qualified name, e.g. "main.sales.customers.email".
  EOT
  type = map(object({
    entity_type = string
    entity_name = string
    tag_key     = string
    tag_value   = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([
      for a in var.tag_assignments :
      contains(["catalogs", "schemas", "tables", "columns", "volumes"], a.entity_type)
    ])
    error_message = "entity_type must be one of: catalogs, schemas, tables, columns, volumes."
  }
}

variable "policies" {
  description = <<-EOT
    ABAC policies (row filter / column mask), keyed by policy name.
    - policy_type: POLICY_TYPE_COLUMN_MASK or POLICY_TYPE_ROW_FILTER
    - on_securable_type: CATALOG | SCHEMA | TABLE (where the policy is attached)
    - for_securable_type: TABLE (only supported value)
    - function_name: fully qualified UDF, e.g. "main.governance.mask_email"
    - column_mask.on_column / match_columns drive which columns are masked/matched.
  EOT
  type = map(object({
    policy_type           = string
    on_securable_type     = string
    on_securable_fullname = string
    for_securable_type    = optional(string, "TABLE")
    to_principals         = list(string)
    except_principals     = optional(list(string), [])
    when_condition        = optional(string)
    comment               = optional(string, "Managed by Terraform")
    function_name         = string
    # column-mask only:
    on_column = optional(string)
    # match rules (used to alias columns matched by tag / expression):
    match_columns = optional(list(object({
      condition = string
      alias     = string
    })), [])
    # extra function arguments passed by column alias or literal constant:
    using = optional(list(object({
      alias    = optional(string)
      constant = optional(string)
    })), [])
  }))
  default = {}
}

variable "bootstrap_sql" {
  description = <<-EOT
    Optional setup SQL run (via the Databricks CLI) BEFORE tag assignments —
    e.g. CREATE TABLE for a demo, or any object that must exist before it can be
    tagged. Keyed by a label. Requires `warehouse_id`. Runs before both
    bootstrap_functions and the tag assignments.
  EOT
  type = map(object({
    sql = string
  }))
  default = {}
}

variable "bootstrap_functions" {
  description = <<-EOT
    Optional SQL UDFs to create (via the Databricks CLI) BEFORE policies that
    reference them. Keyed by function name. Provide the full CREATE FUNCTION
    statement. Requires `warehouse_id` to be set. If left empty, functions are
    assumed to already exist in Unity Catalog.
  EOT
  type = map(object({
    create_sql = string
  }))
  default = {}
}

variable "warehouse_id" {
  description = "SQL warehouse id used to run bootstrap_functions CREATE FUNCTION statements. Required only if bootstrap_functions is non-empty."
  type        = string
  default     = null
}

variable "databricks_cli_profile" {
  description = "Databricks CLI profile used by the UDF bootstrap local-exec. If null, relies on DATABRICKS_HOST/TOKEN env vars."
  type        = string
  default     = null
}
