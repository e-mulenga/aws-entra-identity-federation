variable "group_assignments" {
  description = <<-EOT
    Entra groups (synchronised to IAM Identity Center by SCIM) mapped to Landing Zone permission sets.
    Key: free-form assignment name.
    group_display_name: the group's display name in Identity Center (same as in Entra).
    permission_set: a key of the Landing Zone identity_center_permission_set_arns output.
    account_ids: target accounts; empty means the account of the current credentials.
  EOT
  type = map(object({
    group_display_name = string
    permission_set     = string
    account_ids        = optional(list(string), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for a in values(var.group_assignments) : length(a.group_display_name) > 0])
    error_message = "group_display_name must not be empty."
  }
}

variable "enable_iam_saml_fallback" {
  description = "Create the legacy IAM SAML provider and boundary-capped roles (for accounts or Regions where Identity Center is not used). Off by default."
  type        = bool
  default     = false
}

variable "saml_metadata_document" {
  description = "Path to the Entra Federation Metadata XML (git-ignored). Used only when the fallback is enabled."
  type        = string
  default     = "./federation_metadata.xml"
}

variable "fallback_session_seconds" {
  description = "Maximum session duration of the fallback roles"
  type        = number
  default     = 3600

  validation {
    condition     = var.fallback_session_seconds >= 3600 && var.fallback_session_seconds <= 43200
    error_message = "IAM requires a maximum session between 3600 and 43200 seconds."
  }
}
