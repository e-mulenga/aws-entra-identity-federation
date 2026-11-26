# FinOps and encryption

Dev/Test use AWS-managed keys, Prod uses CMK where governance requires, following the LZ key_strategy.

The Landing Zone `key_strategy` is `aws-managed` and the `shared_kms_keys` ARNs are null. This repository creates no encrypted resources: account assignments and IAM resources are configuration, so there is no key to choose. Terraform state is encrypted by the Landing Zone state bucket.

| Item | Cost |
|---|---|
| IAM Identity Center | No additional charge per AWS; confirm on the AWS pricing page |
| IAM roles, policies, SAML provider | No charge |
| Account assignments | No charge |
| Entra Conditional Access | Requires Entra ID P1 licences |
| Entra PIM for Groups | Requires Entra ID P2 (or Governance) licences |

The licence lines are the real cost drivers; they are Microsoft licences, not AWS charges. Check current Microsoft pricing before enabling Conditional Access or PIM.

Tags `Environment`, `Owner`, `CostCenter`, `Project`, `ManagedBy` are applied to taggable resources through provider default tags.
