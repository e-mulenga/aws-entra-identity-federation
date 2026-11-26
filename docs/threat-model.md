# Threat model

![Security architecture](../architecture/diagrams/security-architecture.png)

**Diagram description:** Entra enforces authentication; Identity Center enforces authorisation through permission sets; this repository adds group-only assignments and the capped fallback. **Service inventory:** Entra ID, IAM Identity Center, CloudTrail, Security Hub, IAM. **Data flow:** assertion to the portal, role session, API calls logged by CloudTrail. **Landing Zone dependencies:** instance, permission sets, CloudTrail, Security Hub.

| # | Threat | Control | Residual risk |
|---|---|---|---|
| 1 | Stolen password used against AWS | Entra MFA and Conditional Access before the SAML assertion | Weak Entra policy configuration |
| 2 | Standing administrator access abused | Admin permission set assigned to a PIM-managed group, eligible-only | PIM approvers colluding |
| 3 | SCIM token leaked | One-year validity, rotation reminders, stored only in Entra, never in this repository; gitleaks in CI | Token compromise until rotation |
| 4 | Identity store edited behind SCIM | SCP denying `identitystore:Create*`, `Update*`, `Delete*` on the delegated administrator (Landing Zone) | Management account is outside SCPs |
| 5 | Wrong person granted access through a user-level assignment | Group-only assignments in code | Console assignments made outside Terraform |
| 6 | Group renamed or deleted in Entra | Group lookup fails the plan | Window between change and next plan |
| 7 | Guest user mismatch (`#EXT#` UPNs) | Documented claim condition (runbook) | Misconfigured claims |
| 8 | Role minted without a boundary (fallback) | Boundary denies `CreateRole` without it | Roles created outside the boundary by other principals |
| 9 | Audit tampering (fallback) | Boundary denies CloudTrail, GuardDuty, Security Hub and Config disable actions | Administrators of other roles |
| 10 | Calls outside approved Regions (fallback) | Region deny with a global-service allow-list | Global services |
| 11 | Secrets in the repository | `.gitignore`, gitleaks | Local history |
