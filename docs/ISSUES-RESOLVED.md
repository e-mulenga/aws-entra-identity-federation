# Issues resolved in the refactor

| # | Issue in the previous repository | Resolution |
|---|---|---|
| 1 | Parallel IAM SAML roles ignored the Landing Zone Identity Center | Entra becomes the external identity provider for the Landing Zone instance; assignments only |
| 2 | `providers.tf` while the README said `versions.tf`; AWS provider `~> 5.0`; Terraform `>= 1.5`; local state | `provider.tf`; provider `>= 6.27.0, < 7.0`; Terraform `>= 1.10`; partial S3 backend with lockfile |
| 3 | Account ID required as an input | Taken from the caller identity |
| 4 | Environments `lab/dev/staging/prod` | `dev/test/prod` with per-environment tfvars and `scripts/tf.sh` |
| 5 | Hard-coded role names | Prefixed with project and environment |
| 6 | README claimed all roles deny CloudTrail changes; the admin role did not | Boundary applies the audit-tampering denies to every fallback role; no standing admin role |
| 7 | DevOps deny list left `iam:PassRole` and `iam:UpdateAssumeRolePolicy` open | Boundary denies escalation actions and requires the boundary on new roles |
| 8 | Permission boundary optional, no Region restriction | Boundary mandatory in the fallback, with a Region deny |
| 9 | Manual app-role values built from Terraform outputs | Not needed with Identity Center (SCIM groups); kept as an output for the fallback |
| 10 | No diagrams, ADRs, threat model, tests, CI or business case | Added |
| 11 | README tool and architecture description used an SSO name for a SAML-role design | Describes Identity Center federation |
