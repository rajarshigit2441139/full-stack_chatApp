
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

create_policy() {
  local POLICY_NAME="$1"
  local POLICY_FILE="$2"

  echo "Creating policy: ${POLICY_NAME}"

  aws iam create-policy \
    --policy-name "$POLICY_NAME" \
    --policy-document "file://${SCRIPT_DIR}/${POLICY_FILE}"
}

create_policy "chatapp-alertmanager-secret-policy" \
  "chatapp-alertmanager-secret-policy.json"

create_policy "chatapp-backend-staging-secret-policy" \
  "chatapp-backend-staging-secret-policy.json"

create_policy "chatapp-backend-prod-secret-policy" \
  "chatapp-backend-prod-secret-policy.json"

create_policy "chatapp-mongodb-staging-secret-policy" \
  "chatapp-mongodb-staging-secret-policy.json"

create_policy "chatapp-mongodb-prod-secret-policy" \
  "chatapp-mongodb-prod-secret-policy.json"

create_policy "aws-lb-permission-policy" \
  "aws-lb-permission-policy.json"

echo "All customer-managed policies created successfully."
