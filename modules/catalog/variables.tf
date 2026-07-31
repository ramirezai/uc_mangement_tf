variable "catalogs" {
  description = "Map of catalogs to create, keyed by catalog name."
  type = map(object({
    comment        = optional(string, "Managed by Terraform")
    owner          = optional(string)
    isolation_mode = optional(string, "OPEN") # OPEN or ISOLATED
    storage_root   = optional(string)         # optional external location path
    properties     = optional(map(string), {})
    force_destroy  = optional(bool, false)
  }))
  default = {}
}
