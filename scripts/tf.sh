#!/usr/bin/env bash
# Runs Terraform for one environment.
# Usage: scripts/tf.sh <dev|test|prod> <init|plan|apply|destroy|output|...> [args]
# State lives in the Landing Zone state bucket named in environments/<env>/backend.hcl (git-ignored);
# key: aws-entra-identity-federation/<env>.tfstate.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV="${1:?env: dev|test|prod}"
CMD="${2:?command}"
shift 2

TF="${TF_BIN:-terraform}"
ENVDIR="$ROOT/environments/$ENV"
[ -f "$ENVDIR/backend.hcl" ] || { echo "missing $ENVDIR/backend.hcl (copy backend.hcl.example)" >&2; exit 2; }

VARS=(-var-file="$ENVDIR/common.tfvars")
[ -f "$ENVDIR/terraform.tfvars" ] && VARS+=(-var-file="$ENVDIR/terraform.tfvars")

case "$CMD" in
  init)
    exec "$TF" -chdir="$ROOT" init -reconfigure -backend-config="$ENVDIR/backend.hcl" \
      -backend-config="key=aws-entra-identity-federation/$ENV.tfstate" "$@" ;;
  plan|apply|destroy|import|refresh)
    exec "$TF" -chdir="$ROOT" "$CMD" "${VARS[@]}" "$@" ;;
  *)
    exec "$TF" -chdir="$ROOT" "$CMD" "$@" ;;
esac
