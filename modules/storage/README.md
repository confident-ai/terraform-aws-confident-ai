# confident-ai - AWS / storage layer

RDS PostgreSQL, S3 buckets, and the app's IAM role wired via **EKS Pod Identity** (not IRSA/OIDC). Optionally an empty Secrets Manager secret + Pod Identity for the External Secrets Operator.

Consumed by the root module; usable standalone against an existing VPC + EKS cluster.

## Identity model - EKS Pod Identity

The app IAM role trusts the `pods.eks.amazonaws.com` service principal, and an `aws_eks_pod_identity_association` maps `(cluster, namespace, service-account)` → role. There is **no** OIDC provider and **no** ServiceAccount annotation, the Helm chart just creates the SA with the matching `name`, and the EKS Pod Identity agent injects credentials.

## Optional secret store

`create_secrets_manager = true` creates an **empty** Secrets Manager secret (no version/values written) plus a Pod Identity association granting the ESO ServiceAccount read access. Populate the secret out-of-band; point the Helm chart's `externalSecrets.remoteKey` at `secrets_manager_secret_name`.

Inputs/outputs are documented inline in `variables.tf` / `outputs.tf`.
