#!/usr/bin/env bash
set -euo pipefail
for ROLE in \
  chatapp-alertmanager-role \
  chatapp-backend-staging-role \
  chatapp-backend-prod-role \
  chatapp-mongodb-staging-role \
  chatapp-mongodb-prod-role \
  chatapp-ebs-csi-controller-role \
  AWSLoadBalancerControllerRole
do
  echo ""
  echo "========== $ROLE =========="

  aws iam get-role \
    --role-name "$ROLE" \
    --query 'Role.AssumeRolePolicyDocument' \
    --output json

  echo "Attached policies:"

  aws iam list-attached-role-policies \
    --role-name "$ROLE" \
    --query 'AttachedPolicies[].PolicyName' \
    --output table
done