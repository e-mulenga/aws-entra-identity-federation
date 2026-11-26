# Migration from the single-account IAM SAML repository

The previous repository (`entra-aws-sso-federation`) created an IAM SAML provider (`EntraID`) and three roles (`AWS-ReadOnly`, `AWS-DevOps`, `AWS-Admin`) with a local state file and an Entra "AWS Single Account Access" application.

| Old | New |
|---|---|
| IAM SAML provider and three IAM roles | Landing Zone IAM Identity Center permission sets, assigned by group |
| Entra gallery app "AWS Single Account Access" with hand-built app roles | Entra gallery app "AWS IAM Identity Center" with SAML and SCIM |
| Per-user app role assignment | Group assignments |
| `AWS-Admin` standing role | Administrator permission set assigned to a PIM group |
| Local state | Landing Zone state bucket, key `aws-entra-identity-federation/<env>.tfstate` |

Steps:

1. Agree the identity source change with the Landing Zone owner (runbook, Before you start). Export the list of current Identity Center users, groups and assignments first.
2. Create the Entra groups and run runbook Parts 1 and 2.
3. Apply this repository (Part 3). Test sign-in through the access portal as a member of each group.
4. Keep the old roles until every user has signed in through the portal at least once.
5. Remove the old Entra "AWS Single Account Access" application, then run `terraform destroy` in the old repository. If you still need IAM roles for an account that has no Identity Center, set `enable_iam_saml_fallback = true` here instead (roles are prefixed with `entra-id-<env>`, so they do not collide with the old names).

The old role names and the `AWS-` prefix are not reused, so both models can coexist during the cutover.
