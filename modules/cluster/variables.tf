variable "clusters" {
  description = "Map of interactive clusters to create, keyed by cluster name."
  type = map(object({
    spark_version           = optional(string) # if null, uses data source LTS (see main.tf)
    node_type_id            = optional(string, "i3.xlarge")
    driver_node_type_id     = optional(string)
    autotermination_minutes = optional(number, 30)
    min_workers             = optional(number, 1)
    max_workers             = optional(number, 4)
    data_security_mode      = optional(string, "USER_ISOLATION") # UC-enabled
    policy_id               = optional(string)
    spark_conf              = optional(map(string), {})
    spark_env_vars          = optional(map(string), {})
    custom_tags             = optional(map(string), {})
    # AWS-specific
    availability         = optional(string, "SPOT_WITH_FALLBACK")
    first_on_demand      = optional(number, 1)
    zone_id              = optional(string, "auto")
    ebs_volume_count     = optional(number)
    ebs_volume_size      = optional(number)
    instance_profile_arn = optional(string)
  }))
  default = {}
}
