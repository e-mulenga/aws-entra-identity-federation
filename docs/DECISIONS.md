# Architecture decision records

## ADR-1: IAM Identity Center instead of IAM SAML roles
Status: accepted. The Landing Zone already runs an Identity Center instance with four permission sets; a second access path (IAM SAML roles) would duplicate governance. Entra becomes the external identity provider; this repository assigns groups to Landing Zone permission sets.
Rejected: keeping per-account IAM SAML roles as the primary model (kept as an optional fallback, ADR-4).

## ADR-2: Consume permission sets, do not define them
Status: accepted. The Landing Zone exports `identity_center_permission_set_arns`. Defining a second set of personas here would split ownership of session length and policies.
Rejected: repository-owned permission sets (roadmap item 6, once the Landing Zone defines the standard).

## ADR-3: Group-only assignments by display name
Status: accepted. Groups are provisioned by SCIM; membership is managed in Entra and reviewed there. Assignments by user would bypass joiner-mover-leaver processes. Lookup by display name is readable; a renamed group fails the plan.

## ADR-4: Optional IAM SAML fallback, off by default
Status: accepted. Accounts or Regions that do not use Identity Center can set `enable_iam_saml_fallback`. Roles are capped by a permission boundary with identity-escalation denies, a boundary requirement on new roles, audit-tampering denies and a Region deny. There is no administrator role.
Rejected: an administrator role in the fallback, because a boundary that blocks escalation defeats administrator access and a standing administrator role is the risk this repository removes.

## ADR-5: Identity store mutation guard is a Landing Zone control
Status: accepted. AWS notes that mutating Identity Store APIs stay available to principals in the management and delegated administrator accounts and may not be corrected by later SCIM syncs. The recommended SCP (deny `identitystore:Create*`, `Update*`, `Delete*` on the delegated administrator) is listed in landing-zone-integration.md for the Landing Zone owner; SCPs do not apply to the management account.

## ADR-6: `identity_center_region` input
Status: accepted. The Landing Zone outputs do not name the instance Region, and the AWS provider needs one. The plan fails when the Landing Zone instance ARN is not found there.

## ADR-7: Manual Entra steps documented, not automated yet
Status: accepted. Switching the Identity Center identity source and generating the SCIM token are console operations. The Entra application can be managed with the `azuread` provider (roadmap).
