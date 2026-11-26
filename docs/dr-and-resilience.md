# Disaster recovery and resilience

![DR diagram](../architecture/diagrams/disaster-recovery-diagram.png)

**Diagram description:** the identity chain is Entra ID, then the Identity Center instance in its Region. **Service inventory:** IAM Identity Center, Entra ID. **Data flow:** SAML and SCIM from Entra to the instance. **Landing Zone dependencies:** the instance and permission sets.

| Scenario | RTO | RPO | Recovery |
|---|---|---|---|
| Assignments lost or changed in the console | 1 hour | 0 (code) | `scripts/tf.sh <env> apply` restores the declared assignments |
| Entra ID outage | Until Microsoft restores service | n/a | Sign-in fails; use the emergency access procedure owned by the account owners |
| SCIM token expired | 4 hours | Last successful sync | Rotate the token (runbook), restart provisioning; existing access continues, changes stop syncing |
| Identity Center Region unavailable | Depends on AWS | 0 for configuration | Re-apply in the other approved Region once the instance exists there (roadmap: additional Regions) |
| Repository state lost | 4 hours | 0 | Restore from the Landing Zone state bucket versions, or import assignments |

Emergency access: keep a procedure that does not depend on Entra (for example sealed root access or a Landing Zone owned break-glass path), tested on a schedule. This repository does not create standing administrator users.
