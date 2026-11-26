# Business case: one workforce identity for AWS

## Problem
Teams that use Microsoft Entra ID for workforce identity often keep separate AWS credentials, so joiners, movers and leavers are handled twice, and standing administrator access accumulates.

## Solution
Entra ID is the single identity provider for the Landing Zone's IAM Identity Center. Groups are synchronised by SCIM and assigned to Landing Zone permission sets by Terraform. MFA, Conditional Access and PIM are enforced in Entra before an AWS session exists.

## Value

| Outcome | Measure |
|---|---|
| No IAM users for people | Access only through the access portal |
| Faster offboarding | Disabling the Entra account ends AWS access at the next sync and session expiry |
| Least standing privilege | Administrator access is eligible-only through PIM |
| Reviewable access | Assignments are code; membership reviews are in Entra |
| One governance point | Permission sets owned by the Landing Zone |

## Cost
No AWS charge for the identity resources in this repository. Microsoft licences for Conditional Access (P1) and PIM (P2) are the cost drivers (docs/finops-and-kms.md).

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| SCIM token expires | Rotation reminders and runbook |
| Identity source change disrupts existing users | Staged migration (MIGRATION.md) |
| Entra outage blocks sign-in | Emergency access procedure outside Entra |
