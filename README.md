# 🔐 AWS Entra Identity Federation

[![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)](https://terraform.io)
[![AWS](https://img.shields.io/badge/AWS-FF9900?style=for-the-badge&logo=amazonaws&logoColor=white)](https://aws.amazon.com)
[![Entra ID](https://img.shields.io/badge/Microsoft_Entra_ID-0078D4?style=for-the-badge&logo=microsoftazure&logoColor=white)](https://entra.microsoft.com)

> Microsoft Entra ID as the external identity provider for the Landing Zone's AWS IAM Identity Center: SAML sign-in, SCIM-provisioned groups, and Terraform-managed group-to-permission-set assignments.

> [!IMPORTANT]
> **This repository is archived. The code now lives in the Landing Zone.**
> The Entra ID group assignments and the optional IAM SAML fallback are part of the `iam-identity-center` module of [aws-enterprise-landing-zone-terraform](https://github.com/e-mulenga/aws-enterprise-landing-zone-terraform). Use that repository for new work. This one is kept as a reference for the design, the diagrams and the decision records.

### Where each part moved

| In this repository | In the Landing Zone |
|---|---|
| `group_assignments` (Entra group → permission set) | `entra_group_assignments` in `environments/common.tfvars`, using account keys (`security`, `logging`, `shared_services`, `development`, `production`) instead of account IDs |
| `modules/iam_saml_fallback` | `enable_iam_saml_fallback` and `entra_saml_metadata_path`, in `modules/iam-identity-center/saml-fallback.tf` |
| Assignment logic (`main.tf`) | `modules/iam-identity-center/entra-federation.tf` |
| `assignments`, `fallback_role_arns`, `fallback_entra_role_values` outputs | `identity_center_entra_group_assignments`, `iam_saml_fallback_role_arns`, `iam_saml_fallback_entra_role_values` |
| Landing Zone remote state consumption | Not needed: the module runs inside the Landing Zone |

SCIM provisioning and the Entra enterprise application are still configured in Entra and Identity Center; the runbook in `docs/runbook.md` remains the guide for that part.

---

## 🎯 Business Problem Solved

| Without federation | With this repository |
|---|---|
| Separate AWS credentials for people | Sign in with Microsoft credentials through the access portal |
| Separate MFA enrolment | Entra MFA and Conditional Access apply before AWS access |
| Manual AWS offboarding | Disable the Entra account; access ends at the next sync and session expiry |
| Standing administrator access | Administrator permission set assigned to a PIM-managed, eligible-only group |
| Access granted per user in the console | Group assignments in code, reviewed in Entra |

---

## 🏗️ Architecture

![Executive view](architecture/diagrams/executive-architecture.png)

![Landing Zone integration](architecture/diagrams/landing-zone-integration.png)

![Sign-in flow](architecture/diagrams/sign-in-flow.png)

![Provisioning flow](architecture/diagrams/provisioning-flow.png)

Four more diagrams are in `architecture/diagrams/`: security architecture, disaster recovery, regional placement and delivery flow.

**Landing Zone:** the Identity Center instance, identity store, permission sets, key strategy and Region contract are consumed through remote state; nothing is recreated ([docs/landing-zone-integration.md](docs/landing-zone-integration.md)).

**Regions:** primary af-south-1, DR eu-west-1, no other Region. A service missing in af-south-1 would run from eu-west-1 through an `ireland` provider alias, with the check date and sources recorded. IAM Identity Center is available in both Regions (checked 2026-11-26), so nothing runs from Ireland: [docs/regional-availability.md](docs/regional-availability.md).

**FinOps and encryption:** Dev/Test use AWS-managed keys, Prod uses CMK where governance requires, following the LZ key_strategy. This repository creates no encrypted resources; the cost drivers are Microsoft licences ([docs/finops-and-kms.md](docs/finops-and-kms.md)).

---

## 📁 Project Structure

```
aws-entra-identity-federation/
├── provider.tf            # Terraform, provider pins, partial S3 backend
├── landing_zone.tf        # remote state, contract preconditions, shared variables
├── main.tf                # group lookups and account assignments
├── variables.tf  outputs.tf
├── modules/iam_saml_fallback/   # optional: IAM SAML provider + boundary-capped roles
├── environments/{dev,test,prod}/ # backend.hcl and tfvars examples, common.tfvars
├── scripts/               # tf.sh, validate.sh, generate-diagrams.py
├── tests/                 # posture tests
├── architecture/diagrams/ # 8 diagrams
├── docs/                  # runbook, migration, ADRs, threat model, RTO/RPO, business case
└── .github/workflows/     # ci.yml, security.yml
```

---

## 🔑 Access Model

| Entra group (example) | Landing Zone permission set | Persona |
|---|---|---|
| `aws-readonly` | `ReadOnlyAccess` | Auditors, viewers |
| `aws-developers` | `DeveloperAccess` | Engineers |
| `aws-security-auditors` | `SecurityAuditorAccess` | Security reviewers |
| `aws-admins-pim` | `AdministratorAccess` | Administrators, eligible-only through Entra PIM |

Permission sets, session lengths and policies are owned by the Landing Zone. Assignments here are group-only and can target additional accounts through `account_ids`.

---

## 🚀 Deployment Guide

Prerequisites: the Landing Zone deployed; Entra groups created; SAML and SCIM connected (the manual steps in [docs/runbook.md](docs/runbook.md), Parts 1 and 2).

```bash
cp environments/dev/backend.hcl.example environments/dev/backend.hcl
cp environments/dev/terraform.tfvars.example environments/dev/terraform.tfvars   # edit values

scripts/tf.sh dev init
scripts/tf.sh dev plan
scripts/tf.sh dev apply
ENV=dev scripts/validate.sh
```

Requirements: Terraform >= 1.10 and the AWS CLI. The Landing Zone output `terraform_state` gives the state bucket, key and Region. Set `identity_center_region` to the Region that hosts the instance (default af-south-1).

Migrating from the earlier IAM-role design: [docs/MIGRATION.md](docs/MIGRATION.md).

---

## 🔐 Security Controls

| Control | Implementation |
|---|---|
| No IAM users for people | Access only through the Identity Center access portal |
| MFA and Conditional Access | Enforced in Entra before the SAML assertion |
| Eligible-only administrator access | Administrator permission set assigned to a PIM-managed group |
| Group-only assignments | Reviewed in Entra; code never assigns users |
| SCIM token handling | Stored only in Entra, one-year validity, rotation runbook, gitleaks in CI |
| Identity store guard | SCP recommendation for the Landing Zone owner (ADR-5) |
| Fallback roles (optional) | Permission boundary: escalation denies, boundary required on new roles, audit-tampering denies, Region deny |

---

## 💰 Cost

No AWS charge for the identity resources here. Microsoft licences for Conditional Access (P1) and PIM (P2) are the cost drivers. Check current pricing on the AWS and Microsoft pricing pages.

---

## 📖 Documentation

[Runbook](docs/runbook.md) · [Migration](docs/MIGRATION.md) · [Business case](docs/BUSINESS-CASE.md) · [Issues resolved](docs/ISSUES-RESOLVED.md) · [Decisions](docs/DECISIONS.md) · [Regional availability](docs/regional-availability.md) · [Landing Zone integration](docs/landing-zone-integration.md) · [Access model](docs/rbac.md) · [FinOps and encryption](docs/finops-and-kms.md) · [Threat model](docs/threat-model.md) · [DR and RTO/RPO](docs/dr-and-resilience.md) · [Testing](docs/testing-strategy.md) · [Roadmap](docs/roadmap.md)

---

## 🧹 Teardown

```bash
scripts/tf.sh dev destroy      # removes the assignments (and the fallback, if enabled)
```

Removing assignments ends access for the affected groups. The Identity Center instance, its identity source and the permission sets belong to the Landing Zone and are not touched.

---

## 👤 Author

**Emmanuel Mulenga** — Multi-Cloud Engineer
- 🌐 [![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2?style=flat&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/emmanuel-mulenga)
- 💻 [![GitHub Profile](https://img.shields.io/badge/GitHub-e--mulenga-181717?style=flat&logo=github)](https://github.com/e-mulenga)

---