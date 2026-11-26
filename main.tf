# Entra groups are provisioned into the Landing Zone identity store by SCIM; this file only assigns
# them to Landing Zone permission sets. Groups must exist before apply (docs/runbook.md).

data "aws_identitystore_group" "this" {
  for_each = var.group_assignments

  identity_store_id = local.identity_store_id

  alternate_identifier {
    unique_attribute {
      attribute_path  = "DisplayName"
      attribute_value = each.value.group_display_name
    }
  }
}

locals {
  assignment_targets = merge([
    for name, a in var.group_assignments : {
      for acct in(length(a.account_ids) > 0 ? a.account_ids : [local.account_id]) :
      "${name}/${acct}" => {
        group_name     = name
        permission_set = a.permission_set
        account_id     = acct
      }
    }
  ]...)
}

resource "aws_ssoadmin_account_assignment" "group" {
  for_each = local.assignment_targets

  instance_arn       = local.identity_center_instance_arn
  permission_set_arn = local.permission_set_arns[each.value.permission_set]

  principal_id   = data.aws_identitystore_group.this[each.value.group_name].group_id
  principal_type = "GROUP"

  target_id   = each.value.account_id
  target_type = "AWS_ACCOUNT"

  lifecycle {
    precondition {
      condition     = contains(keys(local.permission_set_arns), each.value.permission_set)
      error_message = "permission_set '${each.value.permission_set}' is not exported by the Landing Zone (identity_center_permission_set_arns)."
    }
  }

  depends_on = [terraform_data.landing_zone_contract]
}

module "iam_saml_fallback" {
  source = "./modules/iam_saml_fallback"
  count  = var.enable_iam_saml_fallback ? 1 : 0

  name_prefix            = local.name_prefix
  saml_metadata_document = file(var.saml_metadata_document)
  session_seconds        = var.fallback_session_seconds
  approved_regions       = [var.primary_region, var.dr_region]
  account_id             = local.account_id
  partition              = local.partition
}
