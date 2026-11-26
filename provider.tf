terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.27.0, < 7.0"
    }
  }

  # Partial backend: bucket, region, encrypt and lockfile come from environments/<env>/backend.hcl,
  # the key is passed by scripts/tf.sh (aws-entra-identity-federation/<env>.tfstate).
  backend "s3" {}
}

# IAM Identity Center is available in af-south-1 and eu-west-1 (docs/regional-availability.md).
# The provider Region must be the Region that hosts the Landing Zone Identity Center instance;
# landing_zone.tf fails the plan if the instance is not found there.
provider "aws" {
  region = var.identity_center_region

  default_tags {
    tags = local.tags
  }
}
