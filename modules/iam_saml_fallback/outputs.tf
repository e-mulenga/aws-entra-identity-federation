output "role_arns" {
  value = { for k, r in aws_iam_role.persona : k => r.arn }
}

output "entra_role_values" {
  description = "ProviderARN,RoleARN (provider first, role second) for the Entra app role Value field"
  value       = { for k, r in aws_iam_role.persona : k => "${aws_iam_saml_provider.entra.arn},${r.arn}" }
}
