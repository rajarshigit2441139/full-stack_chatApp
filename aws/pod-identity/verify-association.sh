
#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="<clusterName>"
REGION="<Region>"

echo "========== Pod Identity Associations =========="

aws eks list-pod-identity-associations \
  --cluster-name "$CLUSTER_NAME" \
  --region "$REGION" \
  --output table

echo ""
echo "========== Association Details =========="

ASSOCIATION_IDS=$(aws eks list-pod-identity-associations \
  --cluster-name "$CLUSTER_NAME" \
  --region "$REGION" \
  --query 'associations[].associationId' \
  --output text)

for ID in $ASSOCIATION_IDS; do
  echo ""
  echo "Association: $ID"

  aws eks describe-pod-identity-association \
    --cluster-name "$CLUSTER_NAME" \
    --association-id "$ID" \
    --region "$REGION" \
    --query 'association.{Namespace:namespace,ServiceAccount:serviceAccount,RoleArn:roleArn}' \
    --output table
done
