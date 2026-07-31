# ---- Provider / auth ----
variable "databricks_host" {
  description = "Databricks workspace URL. Prefer setting DATABRICKS_HOST env var and leaving this null."
  type        = string
  default     = null
}

variable "databricks_profile" {
  description = "Databricks CLI profile from ~/.databrickscfg. Leave null to use env-var auth."
  type        = string
  default     = null
}

# ---- Account-level auth (only needed for budget policies) ----
variable "databricks_account_host" {
  description = "Databricks account console host, e.g. https://accounts.cloud.databricks.com."
  type        = string
  default     = "https://accounts.cloud.databricks.com"
}

variable "databricks_account_id" {
  description = "Databricks account ID (UUID). Required for budget policies."
  type        = string
  default     = null
}

variable "databricks_account_profile" {
  description = "CLI profile with account-admin auth. Leave null to use env-var auth (DATABRICKS_ACCOUNT_ID etc.)."
  type        = string
  default     = null
}

variable "warehouse_id" {
  description = "SQL warehouse id used to bootstrap ABAC masking/filter UDFs."
  type        = string
  default     = null
}

# ---- Resource inputs (populated by dev.tfvars) ----
variable "catalogs" {
  type    = any
  default = {}
}

variable "schemas" {
  type    = any
  default = {}
}

variable "cluster_policies" {
  type    = any
  default = {}
}

variable "clusters" {
  type    = any
  default = {}
}

variable "grants" {
  type    = any
  default = {}
}

variable "governed_tags" {
  type    = any
  default = {}
}

variable "abac_tag_assignments" {
  type    = any
  default = {}
}

variable "abac_policies" {
  type    = any
  default = {}
}

variable "abac_bootstrap_sql" {
  type    = any
  default = {}
}

variable "abac_bootstrap_functions" {
  type    = any
  default = {}
}

variable "budget_policies" {
  type    = any
  default = {}
}
