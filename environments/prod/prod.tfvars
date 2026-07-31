# =============================================================================
# PROD environment inputs. Stricter defaults: ISOLATED catalogs, no force_destroy.
# Replace placeholder principal/warehouse values with your own.
# =============================================================================

# databricks_profile = "PROD"
# warehouse_id = "prod123warehouse"

# ---- Catalogs ----
# A catalog is bound to storage via `storage_root` (a cloud path), NOT by naming
# an external location directly. Unity Catalog resolves that path against an
# existing external location that covers it. Omit storage_root to use the
# metastore's default managed storage.
# NOTE: changing storage_root later forces the catalog to be re-created.
catalogs = {
  "prod_analytics" = {
    comment        = "Production analytics catalog"
    isolation_mode = "ISOLATED"
    force_destroy  = false

    # Managed location for this catalog. Must be a path covered by an existing
    # external location + storage credential. Leave commented to use metastore default.
    # storage_root = "s3://my-prod-uc-bucket/catalogs/prod_analytics"
  }
}

# ---- Schemas ----
schemas = {
  "prod_analytics.sales" = {
    catalog_name = "prod_analytics"
    schema_name  = "sales"
    comment      = "Sales domain"
  }
  "prod_analytics.governance" = {
    catalog_name = "prod_analytics"
    schema_name  = "governance"
    comment      = "Holds ABAC masking/filter UDFs"
  }
}

# ---- Cluster policies ----
cluster_policies = {
  "prod-standard" = {
    description = "Prod standard cluster policy"
    definition = {
      "node_type_id" = {
        type         = "allowlist"
        values       = ["i3.xlarge", "i3.2xlarge", "i3.4xlarge"]
        defaultValue = "i3.2xlarge"
      }
      "spark_version" = {
        type         = "regex"
        pattern      = "1[6-9]\\..*"
        defaultValue = "16.4.x-scala2.12"
      }
      "autotermination_minutes" = {
        type         = "range"
        maxValue     = 120
        defaultValue = 60
      }
      "custom_tags.team" = {
        type         = "fixed"
        value        = "data-platform"
        defaultValue = "data-platform"
      }
    }
  }
}

# ---- Clusters ----
clusters = {
  "prod-shared" = {
    node_type_id            = "i3.2xlarge"
    min_workers             = 2
    max_workers             = 8
    autotermination_minutes = 60
    data_security_mode      = "USER_ISOLATION"
    availability            = "SPOT_WITH_FALLBACK"
    custom_tags             = { team = "data-platform" }
  }
}

# ---- Grants ----
grants = {
  "catalog-prod-analytics" = {
    securable_type = "catalog"
    securable_name = "prod_analytics"
    grants = [
      { principal = "data-engineers", privileges = ["USE_CATALOG"] },
      { principal = "data-analysts", privileges = ["USE_CATALOG"] },
    ]
  }
  "schema-sales" = {
    securable_type = "schema"
    securable_name = "prod_analytics.sales"
    grants = [
      { principal = "data-engineers", privileges = ["USE_SCHEMA", "SELECT", "MODIFY"] },
      { principal = "data-analysts", privileges = ["USE_SCHEMA", "SELECT"] },
    ]
  }
}

# ---- Governed tags ----
governed_tags = {
  "pii" = {
    description    = "Marks columns containing personally identifiable information"
    allowed_values = ["email", "ssn", "phone", "none"]
  }
  "data_classification" = {
    description    = "Sensitivity classification"
    allowed_values = ["public", "internal", "restricted"]
  }
}

# ---- ABAC: PII email column mask ----
abac_tag_assignments = {
  "customers-email-pii" = {
    entity_type = "columns"
    entity_name = "prod_analytics.sales.customers.email"
    tag_key     = "pii"
    tag_value   = "email"
  }
}

abac_bootstrap_functions = {
  "prod_analytics.governance.mask_email" = {
    create_sql = "CREATE OR REPLACE FUNCTION prod_analytics.governance.mask_email(val STRING) RETURNS STRING RETURN CASE WHEN val IS NULL THEN NULL ELSE concat(left(val, 1), '****@', split(val, '@')[1]) END"
  }
}

abac_policies = {
  "mask-pii-email" = {
    policy_type           = "POLICY_TYPE_COLUMN_MASK"
    on_securable_type     = "CATALOG"
    on_securable_fullname = "prod_analytics"
    for_securable_type    = "TABLE"
    # policy_info resolves ACCOUNT groups only (workspace-local "users"/"admins"
    # do NOT resolve). Use account groups that are assigned to this workspace.
    to_principals     = ["data-analysts", "data-engineers"] # masked
    except_principals = ["platform-admins"]                 # sees unmasked data
    when_condition    = "hasTag('pii')"
    function_name     = "prod_analytics.governance.mask_email"
    on_column         = "pii_col"
    match_columns = [
      { condition = "hasTagValue('pii', 'email')", alias = "pii_col" }
    ]
    using = []
  }
}

# ---- Budget policies ----
budget_policies = {
  "prod-data-platform" = {
    custom_tags = {
      team        = "data-platform"
      environment = "prod"
      cost_center = "1234"
    }
    binding_workspace_ids = []
  }
}
