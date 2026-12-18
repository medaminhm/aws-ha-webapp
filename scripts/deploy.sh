#!/usr/bin/env bash
# Deploy the stack. Usage: ./scripts/deploy.sh [stack-name] [region]
set -euo pipefail

STACK_NAME="${1:-aws-ha-webapp}"
REGION="${2:-us-east-1}"
DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "Deploying stack '$STACK_NAME' in $REGION (takes ~15 min, RDS is the slowest part)..."
aws cloudformation deploy \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --template-file "$DIR/template.yaml" \
  --capabilities CAPABILITY_IAM

echo
aws cloudformation describe-stacks \
  --stack-name "$STACK_NAME" --region "$REGION" \
  --query "Stacks[0].Outputs[].[OutputKey,OutputValue]" --output table
