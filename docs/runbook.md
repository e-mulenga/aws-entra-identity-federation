# Runbook: connecting Entra ID to the Landing Zone Identity Center

Sources: https://docs.aws.amazon.com/singlesignon/latest/userguide/idp-microsoft-entra.html and https://docs.aws.amazon.com/singlesignon/latest/userguide/provision-automatically.html (read 2026-11-26).

## Before you start

- Sign in to Entra as at least Cloud Application Administrator.
- Confirm with the Landing Zone owner which Region hosts the Identity Center instance and what the current identity source is. Changing the identity source to an external identity provider replaces the current one; plan the user and group move first (MIGRATION.md).
- Create the Entra groups you will assign (`aws-readonly`, `aws-developers`, `aws-security-auditors`, `aws-admins-pim`). Only direct members sync: nested groups are not expanded.

## Part 1: SAML

1. IAM Identity Center > Settings > Identity source > Actions > Change identity source > External identity provider. Keep the page open; copy the AWS access portal sign-in URL and download the service provider metadata.
2. Entra admin center > Enterprise applications > New application > **AWS IAM Identity Center** > Create.
3. Single sign-on > SAML > upload the metadata. Check that Identifier equals the Identity Center Issuer URL and Reply URL equals the ACS URL. Paste the access portal sign-in URL as the Sign on URL. Save.
4. Download the Federation Metadata XML from SAML Certificates.
5. Back in Identity Center upload that XML, type `ACCEPT`, and change the identity source.
6. The SAML NameID must match the username mapped in SCIM, or sign-in fails.

## Part 2: SCIM

1. Identity Center > Settings > Identity source > Automatic provisioning > Enable. Copy the SCIM endpoint and access token; they are shown once.
2. Entra > the app > Provisioning > Automatic. Tenant URL is the SCIM endpoint; Secret Token is the access token. Test connection, save.
3. Users and groups: assign the groups. Start provisioning.
4. Verify in Identity Center that the groups exist with "Created by SCIM".
5. Every provisioned user needs a first name, last name, user name and display name, and only one value per list attribute (for example one phone number), or the user is skipped.
6. Guest users: set Name ID claim conditions (members use `user.userprincipalname`; guests use `user.mail`).
7. Store the token only in Entra. It is valid for one year; AWS shows reminders from 90 days out. Rotate before expiry, then delete unused tokens. Expiry stops provisioning.

## Part 3: Terraform

```bash
cp environments/dev/backend.hcl.example environments/dev/backend.hcl
cp environments/dev/terraform.tfvars.example environments/dev/terraform.tfvars   # edit values
scripts/tf.sh dev init
scripts/tf.sh dev plan
scripts/tf.sh dev apply
ENV=dev scripts/validate.sh
```

The apply order matters: groups must exist (Part 2) before the plan can look them up.

## Part 4: Test

Sign in to https://myapps.microsoft.com as a member of each group, open the AWS IAM Identity Center tile, and confirm the right accounts and permission sets appear.
