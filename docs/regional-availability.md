# Regional availability and the Ireland rule

Rule: if a service is not available in af-south-1, it runs from eu-west-1 through an `ireland` provider alias, with the check date and sources recorded. No other Region is used.

Checked on 2026-11-26 against the AWS General Reference endpoint pages:

| Service | af-south-1 | eu-west-1 | Used for | Source |
|---|---|---|---|---|
| AWS IAM Identity Center (`sso`, Identity Store, OIDC) | Yes | Yes | Group assignments | https://docs.aws.amazon.com/general/latest/gr/sso.html |
| AWS IAM and AWS STS | Global service, no Regional endpoint needed for SAML sign-in | n/a | Optional IAM SAML fallback | https://docs.aws.amazon.com/general/latest/gr/iam-service.html |

Both Regions are listed for IAM Identity Center, so nothing runs from Ireland and no `ireland` alias is declared.

An Identity Center instance runs in the Region where it was enabled. The Landing Zone outputs do not name that Region, so this repository takes `identity_center_region` (af-south-1 or eu-west-1) and fails the plan when the Landing Zone instance ARN is not found there (`landing_zone.tf`).

Re-check this table before adding a service. If one fails the check, put only that resource on `provider = aws.ireland`, label it "deployed from eu-west-1" in the README and diagrams, and record data residency, latency and cost in an ADR.
