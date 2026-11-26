# Legacy fallback: IAM SAML federation for accounts that do not use IAM Identity Center.
# Roles are capped by a permission boundary that blocks IAM escalation, audit tampering and
# calls outside the approved Regions. There is no administrator role here: administrator access
# is an Identity Center permission set assigned to a PIM-managed group.

locals {
  boundary_name = "${var.name_prefix}-federation-boundary"
  boundary_arn  = "arn:${var.partition}:iam::${var.account_id}:policy/${local.boundary_name}"

  global_services = ["iam:*", "organizations:*", "sts:*", "cloudfront:*", "route53:*", "route53domains:*", "support:*", "budgets:*", "ce:*", "account:*", "health:*", "trustedadvisor:*", "waf:*", "globalaccelerator:*"]

  personas = {
    readonly = {
      policy_arn = "arn:${var.partition}:iam::aws:policy/ReadOnlyAccess"
      purpose    = "Auditors and viewers"
    }
    devops = {
      policy_arn = "arn:${var.partition}:iam::aws:policy/PowerUserAccess"
      purpose    = "Engineers and builders"
    }
    securityauditor = {
      policy_arn = "arn:${var.partition}:iam::aws:policy/SecurityAudit"
      purpose    = "Security reviewers"
    }
  }
}

resource "aws_iam_saml_provider" "entra" {
  name                   = "${var.name_prefix}-entra"
  saml_metadata_document = var.saml_metadata_document
}

data "aws_iam_policy_document" "boundary" {
  statement {
    sid       = "AllowWithinBoundary"
    effect    = "Allow"
    actions   = ["*"]
    resources = ["*"]
  }

  statement {
    sid    = "DenyIdentityEscalation"
    effect = "Deny"
    actions = [
      "iam:CreateUser", "iam:CreateAccessKey", "iam:CreateLoginProfile", "iam:UpdateLoginProfile",
      "iam:AttachUserPolicy", "iam:PutUserPolicy", "iam:UpdateAssumeRolePolicy",
      "iam:CreateSAMLProvider", "iam:UpdateSAMLProvider", "iam:DeleteSAMLProvider",
      "iam:CreateOpenIDConnectProvider", "organizations:*",
    ]
    resources = ["*"]
  }

  # New roles must carry this boundary, so a federated user cannot mint an unbounded role.
  statement {
    sid       = "RequireBoundaryOnNewRoles"
    effect    = "Deny"
    actions   = ["iam:CreateRole", "iam:PutRolePermissionsBoundary"]
    resources = ["*"]

    condition {
      test     = "StringNotEquals"
      variable = "iam:PermissionsBoundary"
      values   = [local.boundary_arn]
    }
  }

  statement {
    sid       = "ProtectBoundary"
    effect    = "Deny"
    actions   = ["iam:DeleteRolePermissionsBoundary", "iam:DeletePolicy", "iam:CreatePolicyVersion", "iam:SetDefaultPolicyVersion"]
    resources = [local.boundary_arn]
  }

  statement {
    sid    = "DenyAuditTampering"
    effect = "Deny"
    actions = [
      "cloudtrail:DeleteTrail", "cloudtrail:StopLogging", "cloudtrail:UpdateTrail", "cloudtrail:PutEventSelectors",
      "guardduty:DeleteDetector", "guardduty:DisassociateFromMasterAccount", "guardduty:UpdateDetector",
      "securityhub:DisableSecurityHub", "config:StopConfigurationRecorder", "config:DeleteConfigurationRecorder",
    ]
    resources = ["*"]
  }

  statement {
    sid         = "DenyOutsideApprovedRegions"
    effect      = "Deny"
    not_actions = local.global_services
    resources   = ["*"]

    condition {
      test     = "StringNotEquals"
      variable = "aws:RequestedRegion"
      values   = var.approved_regions
    }
  }
}

resource "aws_iam_policy" "boundary" {
  # checkov:skip=CKV_AWS_288:Boundary policy; it caps other roles and its Allow * is narrowed by the explicit denies below
  # checkov:skip=CKV_AWS_289:Boundary policy; permissions are granted by the managed policies on each role
  # checkov:skip=CKV_AWS_290:Boundary policy; write access is limited by the explicit denies and the role policies
  # checkov:skip=CKV_AWS_355:Boundary policy; resource scope is "*" by design and capped by the role policies
  # checkov:skip=CKV_AWS_286:Boundary policy; privilege escalation is denied explicitly
  # checkov:skip=CKV_AWS_287:Boundary policy; credential exposure actions are not granted by the role policies
  name        = local.boundary_name
  description = "Permission boundary for federated roles"
  policy      = data.aws_iam_policy_document.boundary.json
}

data "aws_iam_policy_document" "trust" {
  statement {
    sid     = "AllowEntraSamlFederation"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithSAML"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_saml_provider.entra.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "SAML:aud"
      values   = ["https://signin.aws.amazon.com/saml"]
    }
  }
}

resource "aws_iam_role" "persona" {
  for_each = local.personas

  name                 = "${var.name_prefix}-${each.key}"
  description          = "Entra federated role: ${each.value.purpose}"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = var.session_seconds
  permissions_boundary = aws_iam_policy.boundary.arn

  tags = { Persona = each.key }
}

resource "aws_iam_role_policy_attachment" "persona" {
  for_each = local.personas

  role       = aws_iam_role.persona[each.key].name
  policy_arn = each.value.policy_arn
}
