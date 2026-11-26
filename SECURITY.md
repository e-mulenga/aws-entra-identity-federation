# Security policy

Report vulnerabilities privately through GitHub security advisories on this repository. Do not open a public issue for a vulnerability. Never commit state files, `backend.hcl`, `terraform.tfvars`, `federation_metadata.xml`, SCIM tokens or SAML certificates; CI runs gitleaks on every pull request.
