
#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="<clusterName>"
REGION="<Region>"

ACCOUNT_ID=$(aws sts get-caller-identity \
  --query Account \
  --output text)

create_association() {
  local ROLE_NAME="$1"
  local NAMESPACE="$2"
  local SERVICE_ACCOUNT="$3"

  echo "Creating: ${NAMESPACE}/${SERVICE_ACCOUNT} -> ${ROLE_NAME}"

  aws eks create-pod-identity-association \
    --cluster-name "$CLUSTER_NAME" \
    --role-arn "arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}" \
    --namespace "$NAMESPACE" \
    --service-account "$SERVICE_ACCOUNT" \
    --region "$REGION"
}

# Application identities
create_association "chatapp-alertmanager-role" "monitoring" "monitoring-kube-prometheus-alertmanager"
create_association "chatapp-backend-staging-role" "back" "back-sa"
create_association "chatapp-backend-prod-role" "back-prod" "back-sa"
create_association "chatapp-mongodb-staging-role" "db" "mongodb-secret-sync"
create_association "chatapp-mongodb-prod-role" "db-prod" "mongodb-secret-sync"

# Infrastructure identities
create_association "AWSLoadBalancerControllerRole" "kube-system" "aws-load-balancer-controller"
create_association "chatapp-ebs-csi-controller-role" "kube-system" "ebs-csi-controller-sa"
