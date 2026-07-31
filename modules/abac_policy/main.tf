locals {
  profile_flag = var.databricks_cli_profile != null ? "--profile ${var.databricks_cli_profile}" : ""

  # Statement Execution API payloads, keyed the same as their inputs. jsonencode
  # produces a shell-safe single argument for `databricks api post --json`.
  setup_payloads = {
    for k, v in var.bootstrap_sql : k => jsonencode({
      warehouse_id = var.warehouse_id
      statement    = v.sql
      wait_timeout = "50s"
    })
  }
  function_payloads = {
    for k, v in var.bootstrap_functions : k => jsonencode({
      warehouse_id = var.warehouse_id
      statement    = v.create_sql
      wait_timeout = "50s"
    })
  }
}

# -----------------------------------------------------------------------------
# 0. Bootstrap setup SQL (e.g. CREATE TABLE for a demo) that must exist BEFORE
#    tagging. Runs via the SQL Statement Execution REST API through the CLI.
#    Skipped entirely when warehouse_id is null.
# -----------------------------------------------------------------------------
resource "null_resource" "setup" {
  for_each = var.warehouse_id == null ? {} : var.bootstrap_sql

  triggers = {
    sql          = each.value.sql
    warehouse_id = var.warehouse_id
  }

  provisioner "local-exec" {
    command = "databricks api post /api/2.0/sql/statements ${local.profile_flag} --json ${jsonencode(local.setup_payloads[each.key])}"
  }
}

# -----------------------------------------------------------------------------
# 1. Assign governed tags to UC entities (columns/tables/etc).
#    ABAC policies match objects by these governed tags. Depends on setup SQL so
#    the entity being tagged (e.g. a demo table) exists first.
# -----------------------------------------------------------------------------
resource "databricks_entity_tag_assignment" "this" {
  for_each = var.tag_assignments

  entity_type = each.value.entity_type
  entity_name = each.value.entity_name
  tag_key     = each.value.tag_key
  tag_value   = each.value.tag_value

  depends_on = [null_resource.setup]
}

# -----------------------------------------------------------------------------
# 2. Bootstrap masking / filter UDFs.
#    The provider has no first-class "create SQL function" resource, so we run
#    CREATE FUNCTION through the SQL Statement Execution REST API. Policies
#    depend_on this so the function exists before the policy references it
#    (tag -> UDF -> policy). Skipped when warehouse_id is null.
# -----------------------------------------------------------------------------
resource "null_resource" "functions" {
  for_each = var.warehouse_id == null ? {} : var.bootstrap_functions

  triggers = {
    create_sql   = each.value.create_sql
    warehouse_id = var.warehouse_id
  }

  provisioner "local-exec" {
    command = "databricks api post /api/2.0/sql/statements ${local.profile_flag} --json ${jsonencode(local.function_payloads[each.key])}"
  }

  depends_on = [null_resource.setup]
}

# -----------------------------------------------------------------------------
# 3. ABAC policies (row filter / column mask).
#    NOTE: databricks_policy_info is a plugin-framework resource; nested
#    structures use attribute syntax (= [{...}] / = {...}), not blocks.
# -----------------------------------------------------------------------------
resource "databricks_policy_info" "this" {
  for_each = var.policies

  name                  = each.key
  comment               = each.value.comment
  policy_type           = each.value.policy_type
  on_securable_type     = each.value.on_securable_type
  on_securable_fullname = each.value.on_securable_fullname
  for_securable_type    = each.value.for_securable_type
  to_principals         = each.value.to_principals
  except_principals     = each.value.except_principals
  when_condition        = each.value.when_condition

  match_columns = [
    for m in each.value.match_columns : {
      condition = m.condition
      alias     = m.alias
    }
  ]

  column_mask = each.value.policy_type == "POLICY_TYPE_COLUMN_MASK" ? {
    function_name = each.value.function_name
    on_column     = each.value.on_column
    using = [
      for u in each.value.using : {
        alias    = u.alias
        constant = u.constant
      }
    ]
  } : null

  row_filter = each.value.policy_type == "POLICY_TYPE_ROW_FILTER" ? {
    function_name = each.value.function_name
    using = [
      for u in each.value.using : {
        alias    = u.alias
        constant = u.constant
      }
    ]
  } : null

  # Ordering: governed tag assignment + UDF must exist before the policy.
  depends_on = [
    databricks_entity_tag_assignment.this,
    null_resource.functions,
  ]
}
