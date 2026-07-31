# =============================================================================
# DEV environment inputs. Replace placeholder principal/warehouse values with
# your own. Auth via env vars (DATABRICKS_HOST/TOKEN) or set databricks_profile.
# =============================================================================

# Optional: pin auth explicitly instead of env vars.
databricks_profile = "DEFAULT" # your ~/.databrickscfg workspace profile

# SQL warehouse used to bootstrap ABAC UDFs (only needed if abac_bootstrap_functions is set).
warehouse_id = "<your-sql-warehouse-id>"

# Account-level auth for budget policies. Required if budget_policies is non-empty.
# Find the account ID in the account console (top-right menu). Auth must be account-admin.
# databricks_account_id      = "<your-account-id>"
# databricks_account_profile = "ACCOUNT" # a ~/.databrickscfg profile pointing at the account host

# ---- Catalogs ----
# A catalog is bound to storage via `storage_root` (a cloud path), NOT by naming
# an external location directly. Unity Catalog resolves that path against an
# existing external location that covers it. Omit storage_root to use the
# metastore's default managed storage.
# NOTE: changing storage_root later forces the catalog to be re-created.
catalogs = {
  "dev_analytics" = {
    comment        = "Dev analytics catalog"
    isolation_mode = "OPEN"
    force_destroy  = true # dev only; keep false in prod

    # Managed location for this catalog. Must be a path covered by an existing
    # external location + storage credential. Leave commented to use metastore default.
    # storage_root = "s3://my-uc-bucket/catalogs/dev_analytics"
  }
}

# ---- Schemas (key = "<catalog>.<schema>") ----
# force_destroy = true so `terraform destroy` can drop these even though the ABAC
# bootstrap creates a table (customers) and a function (mask_email) inside them
# that Terraform doesn't track as resources. (dev only; keep false in prod.)
schemas = {
  "dev_analytics.sales" = {
    catalog_name  = "dev_analytics"
    schema_name   = "sales"
    comment       = "Sales domain"
    force_destroy = true
  }
  "dev_analytics.governance" = {
    catalog_name  = "dev_analytics"
    schema_name   = "governance"
    comment       = "Holds ABAC masking/filter UDFs"
    force_destroy = true
  }
}

# ---- Cluster policies ----
cluster_policies = {
  "dev-standard" = {
    description = "Dev standard cluster policy - constrains node types and DBR"
    definition = {
      "node_type_id" = {
        type         = "allowlist"
        values       = ["i3.xlarge", "i3.2xlarge", "m5.xlarge"]
        defaultValue = "i3.xlarge"
      }
      "spark_version" = {
        type         = "regex"
        pattern      = "1[6-9]\\..*" # DBR 16.x+ so ABAC-governed tables are queryable
        defaultValue = "16.4.x-scala2.12"
      }
      "autotermination_minutes" = {
        type         = "range"
        maxValue     = 60
        defaultValue = 30
      }
      "custom_tags.team" = {
        type         = "fixed"
        value        = "data-platform"
        defaultValue = "data-platform"
      }
    }
  }
}

# ---- Clusters (policy_id wired after apply; leave null to omit) ----
clusters = {
  "dev-shared" = {
    node_type_id            = "i3.xlarge"
    min_workers             = 1
    max_workers             = 3
    autotermination_minutes = 30
    data_security_mode      = "USER_ISOLATION"
    availability            = "SPOT_WITH_FALLBACK"
    custom_tags             = { team = "data-platform" }
  }
}

# ---- Grants (permissions) ----
grants = {
  "catalog-dev-analytics" = {
    securable_type = "catalog"
    securable_name = "dev_analytics"
    grants = [
      { principal = "data-engineers", privileges = ["USE_CATALOG", "CREATE_SCHEMA"] },
      { principal = "data-analysts", privileges = ["USE_CATALOG"] },
    ]
  }
  "schema-sales" = {
    securable_type = "schema"
    securable_name = "dev_analytics.sales"
    grants = [
      { principal = "data-engineers", privileges = ["USE_SCHEMA", "CREATE_TABLE", "MODIFY", "SELECT"] },
      { principal = "data-analysts", privileges = ["USE_SCHEMA", "SELECT"] },
    ]
  }
}

# ---- Governed tags (required for ABAC) ----
# NOTE: tag policies are account-level and unique by tag key. `pii` and
# `data_classification` already exist in this account, so we use uniquely
# prefixed keys here to create brand-new ones. (Alternatively, import the
# existing tags instead of creating new ones — see README.)
governed_tags = {
  "dev_analytics_pii" = {
    description    = "Marks columns containing personally identifiable information"
    allowed_values = ["email", "ssn", "phone", "none"]
  }
  "dev_analytics_data_classification" = {
    description    = "Sensitivity classification"
    allowed_values = ["public", "internal", "restricted"]
  }
}

# =============================================================================
# ABAC WORKING EXAMPLE: mask a PII-tagged email column.
# Flow: setup SQL (demo table) -> governed tag -> tag assignment -> UDF -> policy.
# Prereq: set `warehouse_id` above so the setup SQL and UDF can run.
# =============================================================================

# 0. Create a self-contained demo table WITH sample rows (runs first).
#    CTAS + IF NOT EXISTS: one statement, idempotent, seeds data so you can see
#    the mask take effect when you query the table.
abac_bootstrap_sql = {
  "customers-table" = {
    sql = "CREATE TABLE IF NOT EXISTS dev_analytics.sales.customers AS SELECT * FROM VALUES (1, 'Alice Smith', 'alice@example.com'), (2, 'Bob Jones', 'bob@example.com'), (3, 'Carol Lee', 'carol@example.com') AS t(id, name, email)"
  }
}

# 1. Assign the governed tag to the target column.
abac_tag_assignments = {
  "customers-email-pii" = {
    entity_type = "columns"
    entity_name = "dev_analytics.sales.customers.email"
    tag_key     = "dev_analytics_pii"
    tag_value   = "email"
  }
}

# 2. Create the masking UDF (runs via Databricks CLI before the policy).
abac_bootstrap_functions = {
  "dev_analytics.governance.mask_email" = {
    create_sql = "CREATE OR REPLACE FUNCTION dev_analytics.governance.mask_email(val STRING) RETURNS STRING RETURN CASE WHEN val IS NULL THEN NULL ELSE concat(left(val, 1), '****@', split(val, '@')[1]) END"
  }
}

# 3. Column-mask policy: mask any pii-tagged column in the catalog,
#    except for the platform-admins group.
abac_policies = {
  "mask-pii-email" = {
    policy_type           = "POLICY_TYPE_COLUMN_MASK"
    on_securable_type     = "CATALOG"
    on_securable_fullname = "dev_analytics"
    for_securable_type    = "TABLE"
    # policy_info resolves ACCOUNT groups only (workspace-local "users"/"admins"
    # do NOT resolve). Use account groups that are assigned to this workspace.
    to_principals     = ["data-analysts", "data-engineers"] # masked
    except_principals = ["platform-admins"]                 # sees unmasked data
    when_condition    = "hasTag('dev_analytics_pii')"
    function_name     = "dev_analytics.governance.mask_email"
    on_column         = "pii_col"
    match_columns = [
      { condition = "hasTagValue('dev_analytics_pii', 'email')", alias = "pii_col" }
    ]
    using = []
  }
}

# ---- Budget policies ----
# budget_policies = {
#   "dev-data-platform" = {
#     custom_tags = {
#       team        = "data-platform"
#       environment = "dev"
#       cost_center = "1234"
#     }
#     binding_workspace_ids = []
#   }
# }
