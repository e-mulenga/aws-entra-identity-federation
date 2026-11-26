# Access model

| Entra group (example) | Landing Zone permission set | Intended persona | Notes |
|---|---|---|---|
| `aws-readonly` | `ReadOnlyAccess` | Auditors, viewers | Read access includes data reads; scope accounts accordingly |
| `aws-developers` | `DeveloperAccess` | Engineers | Permissions defined by the Landing Zone |
| `aws-security-auditors` | `SecurityAuditorAccess` | Security reviewers | |
| `aws-admins-pim` | `AdministratorAccess` | Administrators | Group managed by Entra PIM for Groups, eligible-only, approval and MFA on activation |

Rules:

- Assignments are made to groups only; there are no user assignments in Terraform.
- Group names are the SCIM display names; changing a name in Entra changes the lookup and fails the plan until the variable is updated.
- A permission set must exist in the Landing Zone output; the plan fails otherwise.
- Session length and permissions are properties of the permission set and are managed by the Landing Zone.
- Accounts: `account_ids` defaults to the current account; list additional accounts per assignment.

## Optional IAM SAML fallback

Three roles (`readonly`, `devops`, `securityauditor`) capped by a boundary. There is no administrator role in the fallback.
