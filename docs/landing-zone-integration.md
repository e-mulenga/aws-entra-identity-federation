# Landing Zone integration

Source of truth: the Landing Zone outputs (`contract_schema_version = "2"`), read through `terraform_remote_state` in `landing_zone.tf`.

![Landing Zone integration](../architecture/diagrams/landing-zone-integration.png)

**Diagram description:** blue is consumed, amber is created. **Service inventory:** IAM Identity Center instance, identity store and permission sets, CloudTrail, Security Hub, remote state (consumed); account assignments and the optional IAM SAML fallback (created). **Data flow:** the state is read once per plan; assignments are written to the Identity Center instance. **Security controls mapping:** see threat-model.md.

## Consumed outputs

| Output | Used for |
|---|---|
| `identity_center_instance_arn` | Instance for every assignment; precondition that it exists in `identity_center_region` |
| `identity_center_store_id` | Looking up the SCIM-provisioned groups |
| `identity_center_permission_set_arns` | Permission sets by key: AdministratorAccess, DeveloperAccess, ReadOnlyAccess, SecurityAuditorAccess |
| `key_strategy` | Reported only; this repository creates no encrypted resources |
| `af_south_1.region`, `eu_west_1.region` | Region contract check |
| `terraform_state` | State bucket, key and Region for `backend.hcl` and the `landing_zone_state_*` variables |
| `contract_schema_version` | Contract guard |

## Never created here

Identity Center instance, identity store, the four standard permission sets, VPCs, KMS keys, CloudTrail, GuardDuty, Security Hub, Config, Access Analyzer, state buckets, OIDC providers.

## Created here

| Resource | When |
|---|---|
| `aws_ssoadmin_account_assignment` per Entra group and account | For every entry in `group_assignments` |
| IAM SAML provider, boundary policy, three persona roles | Only when `enable_iam_saml_fallback = true` |

## Items for the Landing Zone owner

1. Confirm the Region that hosts the Identity Center instance (it is not in the outputs). Exporting it would remove the `identity_center_region` input.
2. Confirm the current identity source. Switching it to Entra (external identity provider) replaces the existing source; see runbook.md and MIGRATION.md.
3. Attach an SCP to the delegated administrator account that denies `identitystore:Create*`, `Update*` and `Delete*`, as AWS recommends for external identity providers (see decisions ADR-5). SCPs do not apply to the management account.
4. Permission set session durations and inline policies belong to the Landing Zone; change them there.
