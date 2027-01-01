#!/usr/bin/env bash
set -euo pipefail

ACCOUNT_ID=$(aws sts get-caller-identity \
  --query Account \
  --output text)

attach_policy() {
  local ROLE="$1"
  local POLICY_ARN="$2"

  aws iam attach-role-policy \
    --role-name "$ROLE" \
    --policy-arn "$POLICY_ARN"

  echo "Attached policy to ${ROLE}: ${POLICY_ARN}"
}

POLICY_PREFIX="arn:aws:iam::${ACCOUNT_ID}:policy"

attach_policy "chatapp-alertmanager-role" \
  "${POLICY_PREFIX}/chatapp-alertmanager-secret-policy"

attach_policy "chatapp-backend-staging-role" \
  "${POLICY_PREFIX}/chatapp-backend-staging-secret-policy"

attach_policy "chatapp-backend-prod-role" \
  "${POLICY_PREFIX}/chatapp-backend-prod-secret-policy"

attach_policy "chatapp-mongodb-staging-role" \
  "${POLICY_PREFIX}/chatapp-mongodb-staging-secret-policy"

attach_policy "chatapp-mongodb-prod-role" \
  "${POLICY_PREFIX}/chatapp-mongodb-prod-secret-policy"

attach_policy "chatapp-ebs-csi-controller-role" \
  "arn:aws:iam::aws:policy/AmazonEBSCSIDriverPolicyV2"

attach_policy "AWSLoadBalancerControllerRole" \
  "${POLICY_PREFIX}/aws-lb-permission-policy"

echo "All role policies attached successfully."
