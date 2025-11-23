#!/bin/bash
# Script to store workspace URL and PAT in AWS Secrets Manager
# Usage: ./store-workspace-credentials.sh <workspace_url> <workspace_pat> <product_name> <environment> <region>

set -e

WORKSPACE_URL=$1
WORKSPACE_PAT=$2
PRODUCT_NAME=$3
ENVIRONMENT=$4
REGION=$5

if [ -z "$WORKSPACE_URL" ] || [ -z "$WORKSPACE_PAT" ] || [ -z "$PRODUCT_NAME" ] || [ -z "$ENVIRONMENT" ] || [ -z "$REGION" ]; then
  echo "Usage: $0 <workspace_url> <workspace_pat> <product_name> <environment> <region>"
  exit 1
fi

SECRET_NAME="${PRODUCT_NAME}-${ENVIRONMENT}-${REGION}-databricks-workspace"

# Check if secret exists
if aws secretsmanager describe-secret --secret-id "$SECRET_NAME" --region "$REGION" >/dev/null 2>&1; then
  echo "Secret $SECRET_NAME already exists. Updating..."
  
  # Update existing secret
  aws secretsmanager update-secret \
    --secret-id "$SECRET_NAME" \
    --secret-string "{\"workspace_url\":\"$WORKSPACE_URL\",\"workspace_pat\":\"$WORKSPACE_PAT\",\"updated_at\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"}" \
    --region "$REGION"
  
  echo "Secret updated successfully!"
else
  echo "Secret $SECRET_NAME does not exist. Creating..."
  
  # Create new secret
  aws secretsmanager create-secret \
    --name "$SECRET_NAME" \
    --description "Databricks workspace URL and PAT for ${PRODUCT_NAME}-${ENVIRONMENT}" \
    --secret-string "{\"workspace_url\":\"$WORKSPACE_URL\",\"workspace_pat\":\"$WORKSPACE_PAT\",\"created_at\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\"}" \
    --region "$REGION"
  
  echo "Secret created successfully!"
fi

echo ""
echo "Secret Name: $SECRET_NAME"
echo "Workspace URL: $WORKSPACE_URL"
echo "PAT: [REDACTED]"
echo ""
echo "You can now use this secret in Terraform without manually passing workspace_url and workspace_pat!"

