# ---- Unity Catalog: catalogs & schemas ----
module "catalog" {
  source   = "../../modules/catalog"
  catalogs = var.catalogs
}

module "schema" {
  source  = "../../modules/schema"
  schemas = var.schemas

  depends_on = [module.catalog]
}

# ---- Compute: cluster policies then clusters ----
module "cluster_policy" {
  source   = "../../modules/cluster_policy"
  policies = var.cluster_policies
}

module "cluster" {
  source   = "../../modules/cluster"
  clusters = var.clusters

  depends_on = [module.cluster_policy]
}

# ---- Permissions ----
module "grants" {
  source = "../../modules/grants"
  grants = var.grants

  depends_on = [module.catalog, module.schema]
}

# ---- Governed tags (required for ABAC) ----
module "governed_tags" {
  source       = "../../modules/governed_tags"
  tag_policies = var.governed_tags
}

# ---- ABAC: tag assignments + UDF bootstrap + policies ----
module "abac" {
  source = "../../modules/abac_policy"

  tag_assignments        = var.abac_tag_assignments
  policies               = var.abac_policies
  bootstrap_sql          = var.abac_bootstrap_sql
  bootstrap_functions    = var.abac_bootstrap_functions
  warehouse_id           = var.warehouse_id
  databricks_cli_profile = var.databricks_profile

  # Governed tags, catalogs and schemas must exist before tagging/policies.
  depends_on = [module.governed_tags, module.catalog, module.schema]
}

# ---- Budget policies (account-level provider) ----
module "budget_policy" {
  source          = "../../modules/budget_policy"
  budget_policies = var.budget_policies

  providers = {
    databricks.account = databricks.account
  }
}
