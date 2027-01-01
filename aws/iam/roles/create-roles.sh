
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TRUST_POLICY="${SCRIPT_DIR}/../trust/pod-identity-trust-policy.json"

create_role() {
  local ROLE_NAME="$1"
  local DESCRIPTION="$2"

  echo "Creating role: $ROLE_NAME"

  aws iam create-role \
    --role-name "$ROLE_NAME" \
    --assume-role-policy-document "file://${TRUST_POLICY}" \
    --description "$DESCRIPTION"
}

create_role \
  "chatapp-alertmanager-role" \
  "EKS Pod Identity role for shared ChatApp Alertmanager"

create_role \
  "chatapp-backend-staging-role" \
  "EKS Pod Identity role for ChatApp staging backend"

create_role \
  "chatapp-backend-prod-role" \
  "EKS Pod Identity role for ChatApp production backend"

create_role \
  "chatapp-mongodb-staging-role" \
  "EKS Pod Identity role for ChatApp staging MongoDB"

create_role \
  "chatapp-mongodb-prod-role" \
  "EKS Pod Identity role for ChatApp production MongoDB"

create_role \
  "chatapp-ebs-csi-controller-role" \
  "EKS Pod Identity role for EBS CSI Controller"

create_role \
  "AWSLoadBalancerControllerRole" \
  "EKS Pod Identity role for AWSLoadBalancer"

echo "All IAM roles created successfully."
