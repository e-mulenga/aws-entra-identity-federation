# Roadmap

1. Manage the Entra side with the `azuread` provider (enterprise app from the gallery template, app role assignments, groups), so the portal steps become code.
2. Attribute-based access control: pass `AccessControl:*` attributes and use them in permission set policies.
3. Identity Center additional Regions (`aws_ssoadmin_region`) for resilience.
4. Automated SCIM token rotation reminder (EventBridge on AWS Health events).
5. Access reviews: Entra access reviews for each assigned group, exported to the audit bucket.
6. Customer-defined permission sets (for example data-engineer) once the Landing Zone defines the policy standard.
