terraform {
  required_version = ">= 1.5.0"

  required_providers {
    databricks = {
      source = "databricks/databricks"
      # Version exposing databricks_policy_info, databricks_tag_policy,
      # and databricks_entity_tag_assignment (Unity Catalog ABAC).
      version = ">= 1.113.0"
    }
    null = {
      source  = "hashicorp/null"
      version = ">= 3.2.0"
    }
  }

  # State is managed locally (terraform.tfstate in this directory).
  # No remote backend is configured.
}
