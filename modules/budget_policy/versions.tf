terraform {
  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = ">= 1.113.0"
      # Budget policies use an account-level provider, passed in by the caller.
      configuration_aliases = [databricks.account]
    }
  }
}
