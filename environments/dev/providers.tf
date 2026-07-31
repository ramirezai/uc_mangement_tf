# Workspace-level Databricks provider (catalogs, schemas, clusters, grants, ABAC).
# Auth is supplied out-of-band (never hardcode secrets):
#   - export DATABRICKS_HOST / DATABRICKS_TOKEN, or
#   - set `profile = var.databricks_profile` to use a ~/.databrickscfg profile.
provider "databricks" {
  host    = var.databricks_host
  profile = var.databricks_profile
}

# Account-level Databricks provider (required for budget policies).
# Needs account-admin auth against the account console host, e.g.:
#   - host  = "https://accounts.cloud.databricks.com"
#   - account_id = var.databricks_account_id
# Auth can also come from a dedicated CLI profile (databricks_account_profile).
provider "databricks" {
  alias      = "account"
  host       = var.databricks_account_host
  account_id = var.databricks_account_id
  profile    = var.databricks_account_profile
}
