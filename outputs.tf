output "identity_center_instance_arn" {
  description = "Landing Zone IAM Identity Center instance (consumed)"
  value       = local.identity_center_instance_arn
}

output "assignments" {
  description = "Group assignments created by this repository"
  value = {
    for k, v in local.assignment_targets : k => {
      group          = var.group_assignments[v.group_name].group_display_name
      permission_set = v.permission_set
      account        = "account-${index(sort(distinct([for t in values(local.assignment_targets) : t.account_id])), v.account_id) + 1}"
    }
  }
}

output "key_strategy" {
  description = "Landing Zone key strategy (this repository creates no encrypted resources)"
  value       = local.key_strategy
}

output "fallback_role_arns" {
  description = "Fallback IAM roles (empty when the fallback is disabled)"
  value       = try(module.iam_saml_fallback[0].role_arns, {})
}

output "fallback_entra_role_values" {
  description = "Values for the Entra app roles, ProviderARN,RoleARN (empty when the fallback is disabled)"
  value       = try(module.iam_saml_fallback[0].entra_role_values, {})
}
