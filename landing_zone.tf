# ============================================================
# Landing Zone consumption (source of truth).
# This repository never creates an IAM Identity Center instance, identity store, permission sets
# for the four standard personas, VPCs, KMS keys, CloudTrail, GuardDuty, Security Hub, Config,
# Access Analyzer, state buckets or OIDC providers.
# ============================================================

variable "landing_zone_state_bucket" {
  description = "S3 bucket holding the Landing Zone Terraform state"
  type        = string
}

variable "landing_zone_state_key" {
  description = "S3 key of the Landing Zone Terraform state"
  type        = string
}

variable "landing_zone_state_region" {
  description = "Region of the Landing Zone state bucket"
  type        = string
}

variable "expected_landing_zone_contract_version" {
  description = "Landing Zone contract_schema_version this repository was written against"
  type        = string
  default     = "2"
}

variable "environment" {
  description = "dev, test or prod"
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be dev, test or prod."
  }
}

variable "primary_region" {
  description = "Primary Region (Cape Town)"
  type        = string
  default     = "af-south-1"

  validation {
    condition     = var.primary_region == "af-south-1"
    error_message = "Approved primary Region is af-south-1."
  }
}

variable "dr_region" {
  description = "DR Region (Ireland). Also where a service missing in af-south-1 would run, through an ireland provider alias."
  type        = string
  default     = "eu-west-1"

  validation {
    condition     = var.dr_region == "eu-west-1"
    error_message = "Approved DR Region is eu-west-1."
  }
}

variable "identity_center_region" {
  description = "Region that hosts the Landing Zone IAM Identity Center instance (af-south-1 or eu-west-1)"
  type        = string
  default     = "af-south-1"

  validation {
    condition     = contains(["af-south-1", "eu-west-1"], var.identity_center_region)
    error_message = "identity_center_region must be af-south-1 or eu-west-1."
  }
}

variable "project_name" {
  description = "Name prefix for resources created here (fallback roles, policies)"
  type        = string
  default     = "entra-id"
}

variable "owner" {
  description = "Owning team (tag)"
  type        = string
}

variable "cost_center" {
  description = "Cost centre (tag)"
  type        = string
}

data "terraform_remote_state" "landing_zone" {
  backend = "s3"

  config = {
    bucket  = var.landing_zone_state_bucket
    key     = var.landing_zone_state_key
    region  = var.landing_zone_state_region
    encrypt = true
  }
}

data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_ssoadmin_instances" "this" {}

locals {
  lz = data.terraform_remote_state.landing_zone.outputs

  account_id  = data.aws_caller_identity.current.account_id
  partition   = data.aws_partition.current.partition
  name_prefix = "${var.project_name}-${var.environment}"

  identity_center_instance_arn = local.lz.identity_center_instance_arn
  identity_store_id            = local.lz.identity_center_store_id
  permission_set_arns          = local.lz.identity_center_permission_set_arns

  key_strategy = local.lz.key_strategy

  tags = {
    Project     = "aws-entra-identity-federation"
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner
    CostCenter  = var.cost_center
  }
}

# ---- Guardrails: fail the plan when the Landing Zone does not fit ----
resource "terraform_data" "landing_zone_contract" {
  lifecycle {
    precondition {
      condition     = local.lz.contract_schema_version == var.expected_landing_zone_contract_version
      error_message = "Landing Zone contract_schema_version is '${local.lz.contract_schema_version}', expected '${var.expected_landing_zone_contract_version}'."
    }
    precondition {
      condition     = local.lz.af_south_1.region == var.primary_region && local.lz.eu_west_1.region == var.dr_region
      error_message = "Landing Zone Regions do not match primary_region/dr_region."
    }
    precondition {
      condition     = local.identity_center_instance_arn != null && local.identity_store_id != null
      error_message = "The Landing Zone does not export an IAM Identity Center instance (identity_center_instance_arn, identity_center_store_id)."
    }
    precondition {
      condition     = contains(tolist(data.aws_ssoadmin_instances.this.arns), local.identity_center_instance_arn)
      error_message = "The Landing Zone Identity Center instance was not found in ${var.identity_center_region}. Set identity_center_region to the Region that hosts it."
    }
    precondition {
      condition     = length(local.permission_set_arns) > 0
      error_message = "The Landing Zone exports no identity_center_permission_set_arns."
    }
  }
}
