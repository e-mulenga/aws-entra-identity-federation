# Testing strategy

| Level | What | Where |
|---|---|---|
| Static | `terraform fmt -check`, `terraform validate` (no backend, no credentials) | `.github/workflows/ci.yml` |
| Unit and posture | Landing Zone preconditions present, provider pins, Region allow-list, no account IDs, no standing admin role in the fallback, boundary controls, group-only assignments, required docs and diagrams | `tests/test_posture.py` |
| Scripts | `bash -n` on every script | CI |
| Security scan | tfsec, Checkov, Trivy, Gitleaks, Bandit | `.github/workflows/security.yml` |
| Plan-time contract | Landing Zone contract guard, instance-in-Region check, permission set exists | every plan |
| End to end | `ENV=<env> scripts/validate.sh`, then sign in through the access portal as a member of each group | per environment |
| Drills | Remove a user from a group and confirm access ends after the next sync; rotate the SCIM token | quarterly |

Run locally: `python3 -I -m unittest discover -s tests`.
