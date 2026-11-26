#!/usr/bin/env bash
# Read-only checks after apply. Usage: ENV=dev scripts/validate.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV="${ENV:?set ENV=dev|test|prod}"
REGION="${AWS_REGION:-af-south-1}"
TF="${TF_BIN:-terraform}"

instance_arn="$("$TF" -chdir="$ROOT" output -raw identity_center_instance_arn)"
echo "Instance: ${instance_arn##*/}"

echo "Identity source and provisioning (expect SCIM-created groups):"
store_id="$(aws sso-admin list-instances --region "$REGION" --query 'Instances[0].IdentityStoreId' --output text)"
aws identitystore list-groups --identity-store-id "$store_id" --region "$REGION" \
  --query 'Groups[].DisplayName' --output table

echo "Assignments created by this repository:"
"$TF" -chdir="$ROOT" output -json assignments > "${TMPDIR:-/tmp}/assignments.$$.json"
python3 - "${TMPDIR:-/tmp}/assignments.$$.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as fh:
    data = json.load(fh)
for key, v in sorted(data.items()):
    print(f"  {v['group']:<32} -> {v['permission_set']:<24} ({v['account']})")
PY
rm -f "${TMPDIR:-/tmp}/assignments.$$.json"
echo "Done. Sign in through the Identity Center access portal as a member of each group to confirm access."
