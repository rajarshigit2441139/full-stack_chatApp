# ChatApp AWS IAM and Secrets Manager Setup

This directory contains scripts and JSON templates for creating the ChatApp AWS secrets, IAM policies, IAM roles, and EKS Pod Identity associations.

The guide assumes that the required ChatApp roles, policies, and secrets are being created from scratch in the target AWS account.

## 1. Repository layout

```text
aws/
├── iam/
│   ├── policies/
│   │   ├── create-policies.sh
│   │   ├── aws-lb-permission-policy.json
│   │   ├── chatapp-alertmanager-secret-policy.json
│   │   ├── chatapp-backend-prod-secret-policy.json
│   │   ├── chatapp-backend-staging-secret-policy.json
│   │   ├── chatapp-mongodb-prod-secret-policy.json
│   │   └── chatapp-mongodb-staging-secret-policy.json
│   ├── roles/
│   │   ├── create-roles.sh
│   │   └── attach-corresponding-policies-with-roles.sh
│   └── trust/
│       └── pod-identity-trust-policy.json
├── pod-identity/
│   ├── pod-identity-association.sh
│   ├── verify-association.sh
│   └── verify-result.sh
└── secrets/
    ├── backend-secret.example.json
    ├── mongodb-password.example.json
    ├── create-secret.sh
    └── create-alertmanager-secret.sh
```

## 2. Prerequisites

Before running the scripts:

- Have access to the target AWS account.
- Install and configure the AWS CLI.
- Ensure the AWS CLI identity has permissions to create Secrets Manager secrets, IAM policies and roles, attach policies, and create/list/describe EKS Pod Identity associations.
- Install `jq`. It is used by `create-alertmanager-secret.sh`.
- Decide on the AWS Region and EKS cluster name.
- Create the EKS cluster before creating the IAM roles, because the trust policy is restricted to that cluster's ARN.

Check the active AWS identity:

```bash
aws sts get-caller-identity
```

The account ID used below is the account returned by this command. Do not copy an account ID from another environment.

---

# Phase A — Resources that can be created before the EKS cluster

Secrets Manager secrets and the customer-managed IAM policies can be created before the EKS cluster. The secret policies need the actual secret ARNs, so create the secrets first.

## 3. Prepare the secret JSON files

The repository contains example files with placeholders. Create working copies:

```bash
cp secrets/backend-secret.example.json secrets/backend-secret.json
cp secrets/mongodb-password.example.json secrets/mongodb-password.json
```

Edit the new files and replace the example values with the real credentials.

### Backend secret

File: `secrets/backend-secret.json`

```json
{
  "jwt-secret": "<YourJwtPass>"
}
```

Replace `<YourJwtPass>` with the actual JWT signing secret.

### MongoDB secret

File: `secrets/mongodb-password.json`

```json
{
  "username": "<MongodbUser>",
  "password": "<MongodbPass>"
}
```

Replace `<MongodbUser>` and `<MongodbPass>` with the MongoDB credentials.

**Security:** Do not commit the populated `backend-secret.json` or `mongodb-password.json` files. Keep only the `.example.json` templates in source control.

## 4. Create backend and MongoDB secrets

Open `secrets/create-secret.sh` and replace:

```bash
REGION="<Region>"
```

with the AWS Region to use, for example:

```bash
REGION="ap-south-1"
```

Run the script from the `aws/` directory:

```bash
./secrets/create-secret.sh
```

The script creates these four secrets:

| Secret name | Description | JSON file |
|---|---|---|
| `chatapp/stage/backend` | ChatApp staging backend secrets | `secrets/backend-secret.json` |
| `chatapp/stage/db` | ChatApp staging MongoDB credentials | `secrets/mongodb-password.json` |
| `chatapp/prod/backend` | ChatApp production backend secrets | `secrets/backend-secret.json` |
| `chatapp/prod/db` | ChatApp production MongoDB credentials | `secrets/mongodb-password.json` |

The script uses `aws secretsmanager create-secret`. It creates new secrets; it does not update an existing secret.

## 5. Create the Alertmanager Gmail secret

`create-alertmanager-secret.sh` creates the fixed secret:

```text
chatapp/staging/monitoring/alertmanager/gmail
```

Use the updated `create-alertmanager-secret.sh` content supplied for this guide. It sets the secret name to `chatapp/staging/monitoring/alertmanager/gmail` and prompts for:

- Description
- AWS Region
- Gmail username
- Gmail app password

The Gmail app password is entered without being displayed. The script validates the inputs and uses `jq` to construct the JSON secret value. Make sure the copy of `create-alertmanager-secret.sh` in the repository is updated to this version before running it; the uploaded archive's copy differs from the updated content supplied with the request.

Run it from the `aws/` directory:

```bash
./secrets/create-alertmanager-secret.sh
```

Use a Gmail app password, not the normal Gmail account password.

## 6. Get the secret ARNs

The IAM secret-access policies must reference the actual ARNs of the secrets created above. Secrets Manager appends a generated suffix to secret ARNs, so use the ARN returned by AWS rather than constructing it manually.

Run these commands in the same Region used to create the secrets:

```bash
aws secretsmanager describe-secret \
  --secret-id chatapp/stage/backend \
  --region <Region> \
  --query ARN \
  --output text

aws secretsmanager describe-secret \
  --secret-id chatapp/prod/backend \
  --region <Region> \
  --query ARN \
  --output text

aws secretsmanager describe-secret \
  --secret-id chatapp/stage/db \
  --region <Region> \
  --query ARN \
  --output text

aws secretsmanager describe-secret \
  --secret-id chatapp/prod/db \
  --region <Region> \
  --query ARN \
  --output text

aws secretsmanager describe-secret \
  --secret-id chatapp/staging/monitoring/alertmanager/gmail \
  --region <Region> \
  --query ARN \
  --output text
```

Replace `<Region>` in the commands with the selected AWS Region.

## 7. Replace the secret ARN placeholders in IAM policy files

Before creating the IAM policies, replace each placeholder with the exact ARN returned by `describe-secret`.

| File | Placeholder | Replace with |
|---|---|---|
| `iam/policies/chatapp-alertmanager-secret-policy.json` | `<AlertManagerGmailSecretsArn>` | ARN of `chatapp/staging/monitoring/alertmanager/gmail` |
| `iam/policies/chatapp-backend-staging-secret-policy.json` | `<BackEndSecretsArnForStage>` | ARN of `chatapp/stage/backend` |
| `iam/policies/chatapp-backend-prod-secret-policy.json` | `<BackEndSecretsArnForProd>` | ARN of `chatapp/prod/backend` |
| `iam/policies/chatapp-mongodb-staging-secret-policy.json` | `<MongoDBSecretsArnForStage>` | ARN of `chatapp/stage/db` |
| `iam/policies/chatapp-mongodb-prod-secret-policy.json` | `<MongoDBSecretsArnForProd>` | ARN of `chatapp/prod/db` |

Keep the staging and production ARNs separate. Do not use a staging secret ARN in a production policy or vice versa.

## 8. Create the customer-managed IAM policies

After replacing all five secret ARN placeholders, run:

```bash
./iam/policies/create-policies.sh
```

This creates the following customer-managed IAM policies:

- `chatapp-alertmanager-secret-policy`
- `chatapp-backend-staging-secret-policy`
- `chatapp-backend-prod-secret-policy`
- `chatapp-mongodb-staging-secret-policy`
- `chatapp-mongodb-prod-secret-policy`
- `aws-lb-permission-policy`

The EBS CSI role uses the AWS-managed `AmazonEBSCSIDriverPolicyV2`; it is attached in the role-policy attachment stage and is not created by `create-policies.sh`.

At this point, the secrets and customer-managed policies can exist before the EKS cluster.

---

# Phase B — Resources that require the EKS cluster

## 9. Create the EKS cluster

Create the EKS cluster and wait until it is active.

For the remaining steps, use the exact cluster name and AWS Region of this cluster.

The IAM trust policy is restricted to this cluster's ARN. Therefore, the cluster must exist before completing the trust policy and creating the IAM roles.

## 10. Get the AWS account ID and cluster ARN

Get the account ID:

```bash
aws sts get-caller-identity \
  --query Account \
  --output text
```

Get the cluster ARN:

```bash
aws eks describe-cluster \
  --name <clusterName> \
  --region <Region> \
  --query cluster.arn \
  --output text
```

Replace `<clusterName>` and `<Region>` in the command with the actual cluster name and Region.

## 11. Replace the trust policy placeholders

Edit:

```text
iam/trust/pod-identity-trust-policy.json
```

Replace the following values:

| Placeholder | Replace with |
|---|---|
| `<AccountId>` | AWS account ID returned by `aws sts get-caller-identity` |
| `<ClusterArn>` | Exact cluster ARN returned by `aws eks describe-cluster` |

The trust policy allows the EKS Pod Identity service (`pods.eks.amazonaws.com`) to assume the role and restricts the request to the specified AWS account and EKS cluster.

All roles created by `create-roles.sh` use this trust policy.

## 12. Create IAM roles

Run:

```bash
./iam/roles/create-roles.sh
```

The script creates these roles:

- `chatapp-alertmanager-role`
- `chatapp-backend-staging-role`
- `chatapp-backend-prod-role`
- `chatapp-mongodb-staging-role`
- `chatapp-mongodb-prod-role`
- `chatapp-ebs-csi-controller-role`
- `AWSLoadBalancerControllerRole`

## 13. Attach IAM policies to roles

After the roles and policies exist, run:

```bash
./iam/roles/attach-corresponding-policies-with-roles.sh
```

The script obtains the AWS account ID dynamically and attaches the corresponding policies to the roles.

The EBS CSI role receives the AWS-managed `AmazonEBSCSIDriverPolicyV2` policy.

## 14. Verify IAM role configuration

Run:

```bash
./pod-identity/verify-result.sh
```

This displays each role's trust policy and attached managed policy names.

Review the output to confirm that the intended roles and policies are present.

## 15. Install the EKS Pod Identity Agent

Before relying on Pod Identity for workloads, ensure the EKS Pod Identity Agent add-on is installed and healthy on the cluster.

Also ensure the workload namespaces and Kubernetes service accounts used by the associations are created with the exact names listed in the next section.

## 16. Configure Pod Identity association script

Edit both files:

```text
pod-identity/pod-identity-association.sh
pod-identity/verify-association.sh
```

Replace:

| Placeholder | Replace with |
|---|---|
| `<clusterName>` | Actual EKS cluster name |
| `<Region>` | AWS Region where the cluster exists |

The association script obtains the AWS account ID dynamically. No account ID needs to be hardcoded in the script.

## 17. Create Pod Identity associations

Run:

```bash
./pod-identity/pod-identity-association.sh
```

The script creates these associations:

| Namespace | Kubernetes service account | IAM role |
|---|---|---|
| `monitoring` | `monitoring-kube-prometheus-alertmanager` | `chatapp-alertmanager-role` |
| `back` | `back-sa` | `chatapp-backend-staging-role` |
| `back-prod` | `back-sa` | `chatapp-backend-prod-role` |
| `db` | `mongodb-secret-sync` | `chatapp-mongodb-staging-role` |
| `db-prod` | `mongodb-secret-sync` | `chatapp-mongodb-prod-role` |
| `kube-system` | `aws-load-balancer-controller` | `AWSLoadBalancerControllerRole` |
| `kube-system` | `ebs-csi-controller-sa` | `chatapp-ebs-csi-controller-role` |

## 18. Verify Pod Identity associations

Run:

```bash
./pod-identity/verify-association.sh
```

The script lists the cluster's Pod Identity associations and describes each association's namespace, service account, and IAM role ARN.

Compare the results with the mapping table above.

---

# Placeholder reference

Use this table as the complete placeholder checklist for the files in this repository.

| File | Placeholder | Required replacement |
|---|---|---|
| `iam/trust/pod-identity-trust-policy.json` | `<AccountId>` | Target AWS account ID |
| `iam/trust/pod-identity-trust-policy.json` | `<ClusterArn>` | Target EKS cluster ARN |
| `iam/policies/chatapp-alertmanager-secret-policy.json` | `<AlertManagerGmailSecretsArn>` | Alertmanager Gmail secret ARN |
| `iam/policies/chatapp-backend-staging-secret-policy.json` | `<BackEndSecretsArnForStage>` | Staging backend secret ARN |
| `iam/policies/chatapp-backend-prod-secret-policy.json` | `<BackEndSecretsArnForProd>` | Production backend secret ARN |
| `iam/policies/chatapp-mongodb-staging-secret-policy.json` | `<MongoDBSecretsArnForStage>` | Staging MongoDB secret ARN |
| `iam/policies/chatapp-mongodb-prod-secret-policy.json` | `<MongoDBSecretsArnForProd>` | Production MongoDB secret ARN |
| `pod-identity/pod-identity-association.sh` | `<clusterName>` | EKS cluster name |
| `pod-identity/pod-identity-association.sh` | `<Region>` | AWS Region |
| `pod-identity/verify-association.sh` | `<clusterName>` | EKS cluster name |
| `pod-identity/verify-association.sh` | `<Region>` | AWS Region |
| `secrets/create-secret.sh` | `<Region>` | AWS Region |
| `secrets/backend-secret.example.json` | `<YourJwtPass>` | Actual JWT signing secret in the working copy |
| `secrets/mongodb-password.example.json` | `<MongodbUser>` | Actual MongoDB username in the working copy |
| `secrets/mongodb-password.example.json` | `<MongodbPass>` | Actual MongoDB password in the working copy |

The Alertmanager script asks for its description, Region, Gmail username, and Gmail app password at runtime. Its secret name is set in the script.

The following are not replacement placeholders:

- `${ACCOUNT_ID}` in the role-policy attachment script is populated dynamically from AWS STS.
- ARN wildcards such as `arn:aws:ec2:*:*:security-group/*` in `aws-lb-permission-policy.json` are intentional IAM resource patterns.
- `arn:aws:iam::aws:policy/AmazonEBSCSIDriverPolicyV2` is the fixed ARN of an AWS-managed policy.

## Important security notes

- Do not commit populated secret JSON files or real credentials.
- Do not commit real account-specific secret ARNs or cluster ARNs if this repository is intended to remain reusable across accounts.
- Keep production and staging secret ARNs and role permissions separated.
- The scripts use create operations. If a role, policy, secret, or association already exists, AWS may reject the creation; inspect existing resources rather than assuming the operation is an update.
- Creating a Pod Identity association proves that EKS accepted the association. It does not by itself prove that a running pod successfully obtains credentials or reads a secret. Runtime validation requires a pod using the associated service account.
