"""Static posture checks (no AWS access, no Terraform needed)."""
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parent.parent
SKIP_DIRS = {"__pycache__", ".git", "tests", ".terraform"}


def read(p):
    with open(p, encoding="utf-8") as fh:
        return fh.read()


def text_files():
    for p in ROOT.rglob("*"):
        if p.is_file() and not (set(p.relative_to(ROOT).parts) & SKIP_DIRS):
            if p.suffix in {".tf", ".md", ".sh", ".py", ".yml", ".example", ".tfvars"} or p.name == ".gitignore":
                yield p


class Posture(unittest.TestCase):
    def test_provider_file_and_pins(self):
        self.assertTrue((ROOT / "provider.tf").exists())
        self.assertFalse((ROOT / "versions.tf").exists())
        t = read(ROOT / "provider.tf")
        self.assertIn('version = ">= 6.27.0, < 7.0"', t)
        self.assertIn('required_version = ">= 1.10.0"', t)
        self.assertIn('backend "s3" {}', t)

    def test_contract_guard(self):
        t = read(ROOT / "landing_zone.tf")
        self.assertIn('default     = "2"', t)
        self.assertIn("contract_schema_version", t)
        self.assertIn("identity_center_instance_arn", t)
        self.assertIn("identity_center_permission_set_arns", t)

    def test_regions_only_approved(self):
        for p in ROOT.rglob("*.tf"):
            for m in re.findall(r'"((?:us|eu|ap|sa|ca|me|af)-[a-z]+-\d)"', read(p)):
                self.assertIn(m, {"af-south-1", "eu-west-1"}, p)

    def test_landing_zone_resources_not_recreated(self):
        banned = ["aws_ssoadmin_permission_set", "aws_kms_key", "aws_cloudtrail", "aws_guardduty_detector",
                  "aws_securityhub_account", "aws_accessanalyzer_analyzer", "aws_vpc", "aws_identitystore_user"]
        for p in ROOT.rglob("*.tf"):
            t = read(p)
            for b in banned:
                self.assertNotIn(f'resource "{b}"', t, f"{b} in {p}")

    def test_assignments_are_group_only(self):
        t = read(ROOT / "main.tf")
        self.assertIn('principal_type = "GROUP"', t)
        self.assertNotIn('principal_type = "USER"', t)

    def test_fallback_has_no_admin_role_and_has_boundary_controls(self):
        t = read(ROOT / "modules/iam_saml_fallback/main.tf")
        self.assertNotIn("AdministratorAccess", t)
        for needle in ["RequireBoundaryOnNewRoles", "DenyAuditTampering", "DenyOutsideApprovedRegions",
                       "DenyIdentityEscalation", "permissions_boundary", "SAML:aud"]:
            self.assertIn(needle, t)

    def test_fallback_is_off_by_default(self):
        t = read(ROOT / "variables.tf")
        block = t.split('variable "enable_iam_saml_fallback"')[1].split("}")[0]
        self.assertIn("default     = false", block)

    def test_environments(self):
        self.assertEqual(sorted(p.name for p in (ROOT / "environments").iterdir()), ["dev", "prod", "test"])

    def test_readme_has_encryption_statement(self):
        self.assertIn("Dev/Test use AWS-managed keys, Prod uses CMK where governance requires, following the LZ key_strategy.",
                      read(ROOT / "README.md"))

    def test_only_terraform_is_referenced(self):
        word = "".join(["to", "fu"])
        for p in text_files():
            self.assertNotIn(word, read(p).lower(), p)

    def test_no_account_ids(self):
        for p in text_files():
            self.assertIsNone(re.search(r"(?<![0-9a-zA-Z])\d{12}(?![0-9a-zA-Z])", read(p)), p)

    def test_no_secrets_or_metadata_committed(self):
        self.assertIn("federation_metadata.xml", read(ROOT / ".gitignore"))
        self.assertFalse((ROOT / "federation_metadata.xml").exists())

    def test_required_docs_and_diagrams(self):
        for n in ["BUSINESS-CASE.md", "ISSUES-RESOLVED.md", "DECISIONS.md", "threat-model.md", "dr-and-resilience.md",
                  "finops-and-kms.md", "testing-strategy.md", "roadmap.md", "regional-availability.md",
                  "landing-zone-integration.md", "runbook.md", "MIGRATION.md", "rbac.md"]:
            self.assertTrue((ROOT / "docs" / n).exists(), n)
        self.assertEqual(len(list((ROOT / "architecture/diagrams").glob("*.png"))), 8)


if __name__ == "__main__":
    unittest.main()
