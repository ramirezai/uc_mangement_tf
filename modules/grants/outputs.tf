output "managed_securables" {
  description = "List of securable full names that have grants managed here."
  value       = [for k, v in var.grants : v.securable_name]
}
