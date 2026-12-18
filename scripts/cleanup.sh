#!/usr/bin/env bash
# Delete EVERYTHING to stop charges. Usage: ./scripts/cleanup.sh [stack-name] [region]
set -euo pipefail

STACK_NAME="${1:-aws-ha-webapp}"
REGION="${2:-us-east-1}"

echo "Deleting stack '$STACK_NAME' in $REGION..."
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"
echo "Done. All resources (NAT Gateway, ALB, EC2, RDS) have been removed."
