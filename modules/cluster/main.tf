# Default to a recent LTS runtime (>= 16.4) so tables governed by ABAC
# row-filter / column-mask policies remain queryable from these clusters.
data "databricks_spark_version" "lts" {
  long_term_support = true
}

resource "databricks_cluster" "this" {
  for_each = var.clusters

  cluster_name            = each.key
  spark_version           = coalesce(each.value.spark_version, data.databricks_spark_version.lts.id)
  node_type_id            = each.value.node_type_id
  driver_node_type_id     = each.value.driver_node_type_id
  autotermination_minutes = each.value.autotermination_minutes
  data_security_mode      = each.value.data_security_mode
  policy_id               = each.value.policy_id
  spark_conf              = each.value.spark_conf
  spark_env_vars          = each.value.spark_env_vars
  custom_tags             = each.value.custom_tags

  autoscale {
    min_workers = each.value.min_workers
    max_workers = each.value.max_workers
  }

  aws_attributes {
    availability         = each.value.availability
    first_on_demand      = each.value.first_on_demand
    zone_id              = each.value.zone_id
    ebs_volume_count     = each.value.ebs_volume_count
    ebs_volume_size      = each.value.ebs_volume_size
    instance_profile_arn = each.value.instance_profile_arn
  }
}
